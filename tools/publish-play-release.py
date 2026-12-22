#!/usr/bin/env python3
"""Publish an already verified AAB through a single Google Play edit."""

import json
import re
import sys
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import quote
from urllib.request import Request, urlopen

from play_release import MAX_VERSION_CODE, git_sha, required, sha256, target


PLAY = "https://androidpublisher.googleapis.com"


class ApiError(RuntimeError):
    pass


def request(method, url, token, data=None, content_type="application/json", timeout=30):
    if isinstance(data, dict):
        data = json.dumps(data).encode()
    req = Request(url, data=data, method=method, headers={
        "Content-Type": content_type, "Accept": "application/json",
    })
    req.add_unredirected_header("Authorization", f"Bearer {token}")
    try:
        with urlopen(req, timeout=timeout) as result:
            body = result.read()
            return json.loads(body) if body else {}
    except HTTPError as exc:
        try:
            error = json.load(exc).get("error", {})
            detail = ": " + str(error.get("message", ""))[:600]
            # Remove the OAuth credential even if a provider echoes it.
            detail = detail.replace(token, "[REDACTED]")
        except (ValueError, AttributeError):
            detail = ""
        raise ApiError(f"{method} failed with HTTP {exc.code}{detail}") from None


def github_api():
    repo = required("GITHUB_REPOSITORY")
    if not re.fullmatch(r"[\w.-]+/[\w.-]+", repo):
        raise ValueError("Invalid GitHub repository")
    return f"https://api.github.com/repos/{repo}", required("GH_TOKEN")


def require_production_approval():
    if target()[2] != "production":
        raise ValueError("Approval verification is only for a production release")
    github, token = github_api()
    environment = "android-production-publish"
    config = request("GET", f"{github}/environments/{environment}", token)
    if not any(rule.get("type") == "required_reviewers" and rule.get("reviewers")
               for rule in config.get("protection_rules", [])):
        raise ValueError("Configure required reviewers on android-production-publish")
    run = int(required("GITHUB_RUN_ID"))
    reviews = request("GET", f"{github}/actions/runs/{run}/approvals", token)
    if not any(
        review["state"] == "approved" and any(item["id"] == config["id"] for item in review["environments"])
        for review in reviews
    ):
        raise ValueError("This run has no recorded production approval")


def still_current(commit):
    branch = required("GITHUB_REF").removeprefix("refs/heads/")
    github, token = github_api()
    tip = request("GET", f"{github}/git/ref/heads/{branch}", token)["object"]["sha"]
    if tip == commit:
        return True
    comparison = request("GET", f"{github}/compare/{commit}...{tip}?per_page=1", token)
    files = comparison["files"]
    if comparison["status"] != "ahead" or len(files) >= 300:
        return False
    for item in files:
        for name in (item["filename"], item.get("previous_filename", "")):
            if (
                (name.startswith(("apps/mobile/", "packages/contracts/clients/dart/")) and not name.endswith(".md"))
                or name in {".github/workflows/mobile.yml", ".github/workflows/android-release.yml"}
                or name.startswith("tools/") and ("play_release" in name or "play-release" in name or "mobile" in name)
            ):
                return False
    return True


def verified_artifact(directory):
    _, package, track, _ = target()
    bundle = directory / "app.aab"
    metadata = json.loads((directory / "release.json").read_text())
    code = int(required("PLAY_EXPECTED_VERSION_CODE"))
    expected = required("PLAY_EXPECTED_SHA256")
    if not 0 < code <= MAX_VERSION_CODE or not re.fullmatch("[0-9a-f]{64}", expected):
        raise ValueError("Invalid verified bundle outputs")
    if any(metadata.get(key) != value for key, value in {
        "source_sha": git_sha(), "package": package, "track": track,
        "version_code": code, "bundle_sha256": expected, "bundle_bytes": bundle.stat().st_size,
    }.items()) or sha256(bundle) != expected:
        raise ValueError("Play artifact does not match the verified build")
    return bundle, metadata


def publish(directory):
    bundle, metadata = verified_artifact(directory)
    if metadata["track"] == "production":
        require_production_approval()
    if not still_current(metadata["source_sha"]):
        print("The release branch has newer Android changes or was rewritten. This run will not publish.")
        return

    token = required("PLAY_ACCESS_TOKEN")
    package, track, code = (metadata[key] for key in ("package", "track", "version_code"))
    app = f"/androidpublisher/v3/applications/{package}/edits"
    edit_id = quote(request("POST", PLAY + app, token, {})["id"], safe="")
    edit = PLAY + app + "/" + edit_id
    committed = False
    try:
        existing = request("GET", edit + f"/tracks/{track}", token)
        # Older Play track entries can omit releases.
        releases = existing.get("releases", [])
        versions = {int(value) for release in releases for value in release.get("versionCodes", [])}
        if max(versions, default=0) > code:
            raise ValueError("Play already has a newer release on this track")
        uploaded = request("GET", edit + "/bundles", token).get("bundles", [])
        prior = next((item for item in uploaded if item["versionCode"] == code), None)
        if prior is not None and prior.get("sha256", "").lower() != metadata["bundle_sha256"]:
            raise ValueError("This Play version code is already assigned to a different bundle")
        if code in versions:
            if prior is not None and any(
                release["status"] == "completed" and str(code) in release.get("versionCodes", [])
                for release in releases
            ):
                print(f"{package} {code} is already published on {track}.")
                return
            raise ValueError("This bundle already has a draft, staged or halted release on the target track")
        if any(release.get("status") in {"draft", "inProgress", "halted"} for release in releases):
            raise ValueError("Resolve the existing draft or staged rollout in Play Console before publishing")
        if prior is None:
            uploaded_bundle = request(
                "POST", PLAY + "/upload" + app + f"/{edit_id}/bundles?uploadType=media",
                token, bundle.read_bytes(), content_type="application/octet-stream", timeout=180,
            )
            if uploaded_bundle["versionCode"] != code or uploaded_bundle.get("sha256", "").lower() != metadata["bundle_sha256"]:
                raise ValueError("Uploaded Play bundle does not match the verified artifact")
        request("PUT", edit + f"/tracks/{track}", token, {
            "track": track,
            "releases": [{
                "name": f"{metadata['version_name']} ({code}) / {metadata['source_sha'][:8]}",
                "status": "completed",
                "versionCodes": [str(code)],
            }],
        })
        request("POST", edit + ":validate", token)
        if not still_current(metadata["source_sha"]):
            print("The Android candidate was superseded during upload. Discarding the uncommitted Play edit.")
            return
        request("POST", edit + ":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW", token)
        committed = True
        print(f"Submitted {package} version code {code} to Play track {track}.")
    finally:
        if not committed:
            try:
                request("DELETE", edit, token)
            except (RuntimeError, OSError):
                print("Play edit cleanup could not be verified. Check Play Console before retrying.", file=sys.stderr)


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2:
            raise ValueError("Supply the verified artifact directory or --check-production-approval")
        if sys.argv[1] == "--check-production-approval":
            require_production_approval()
            print("GitHub recorded approval for this production release run.")
        else:
            publish(Path(sys.argv[1]))
    except (KeyError, ValueError, OSError, ApiError) as exc:
        raise SystemExit(f"Play release stopped: {exc}") from None
