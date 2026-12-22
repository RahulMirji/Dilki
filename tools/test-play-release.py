#!/usr/bin/env python3
"""Exercise release guardrails without contacting GitHub or Google Play."""

import contextlib
import importlib.util
import io
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from play_release import sha256


spec = importlib.util.spec_from_file_location("publish", Path(__file__).with_name("publish-play-release.py"))
publish = importlib.util.module_from_spec(spec)
spec.loader.exec_module(publish)


class PublishTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.directory = Path(temp.name)
        self.bundle = self.directory / "app.aab"
        self.bundle.write_bytes(b"verified test bundle")
        self.metadata = {
            "package": "in.dilki.mobile.stg", "track": "internal", "source_sha": "a" * 40,
            "version_name": "1.0.0", "version_code": 100001, "bundle_bytes": self.bundle.stat().st_size,
            "bundle_sha256": sha256(self.bundle),
        }
        self.write_metadata()
        env = patch.dict(os.environ, {
            "GITHUB_EVENT_NAME": "push", "GITHUB_REF": "refs/heads/dev", "GITHUB_SHA": "a" * 40,
            "GITHUB_RUN_ID": "123", "GITHUB_REPOSITORY": "example/dilki",
            "PLAY_EXPECTED_VERSION_CODE": "100001", "PLAY_EXPECTED_SHA256": sha256(self.bundle),
            "PLAY_ACCESS_TOKEN": "test", "GH_TOKEN": "test",
        }, clear=True)
        env.start()
        self.addCleanup(env.stop)
        output = contextlib.redirect_stdout(io.StringIO())
        output.__enter__()
        self.addCleanup(output.__exit__, None, None, None)

    def write_metadata(self):
        (self.directory / "release.json").write_text(json.dumps(self.metadata))

    def run_publish(self, *, release=None, newer_file=None, upload_hash=None):
        requests = []
        branch_tips = iter(["a" * 40, "b" * 40 if newer_file else "a" * 40])
        github = "https://api.github.com/repos/example/dilki"

        def respond(method, url, token, data=None, **kwargs):
            requests.append((method, url, data))
            if url == f"{github}/git/ref/heads/dev":
                return {"object": {"sha": next(branch_tips)}}
            if url.startswith(f"{github}/compare/"):
                return {"status": "ahead", "files": [{"filename": newer_file}]}
            if method == "POST" and url.endswith("/edits"):
                return {"id": "e"}
            if method == "GET" and url.endswith("/tracks/internal"):
                return {"releases": [release] if release else []}
            if method == "GET" and url.endswith("/bundles"):
                return {}
            if method == "POST" and url.endswith("uploadType=media"):
                return {"versionCode": 100001, "sha256": upload_hash or self.metadata["bundle_sha256"]}
            return {}

        self.requests = requests
        with patch.object(publish, "request", side_effect=respond):
            publish.publish(self.directory)

    def test_staging_only_commits_the_internal_edit_after_validation(self):
        self.run_publish()
        play_urls = [url for _, url, _ in self.requests if url.startswith(publish.PLAY)]
        self.assertTrue(all("/in.dilki.mobile.stg/" in url for url in play_urls))
        track = next(data for method, _, data in self.requests if method == "PUT")
        self.assertEqual(track["track"], "internal")
        self.assertEqual(track["releases"][0]["versionCodes"], ["100001"])
        self.assertTrue(self.requests[-3][1].endswith(":validate"))
        self.assertTrue(self.requests[-2][1].endswith("/git/ref/heads/dev"))
        self.assertTrue(self.requests[-1][1].endswith(":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW"))

    def test_production_cannot_publish_staging_artifact(self):
        with patch.dict(os.environ, GITHUB_REF="refs/heads/main"), patch.object(publish, "request") as api:
            with self.assertRaisesRegex(ValueError, "does not match"):
                publish.publish(self.directory)
            api.assert_not_called()

    def test_tampered_bundle_is_rejected_before_requesting_an_edit(self):
        self.bundle.write_bytes(b"tampered-test-bundle-")
        with patch.object(publish, "request") as api:
            with self.assertRaisesRegex(ValueError, "does not match"):
                publish.publish(self.directory)
            api.assert_not_called()

    def test_play_hash_mismatch_and_stale_upload_never_commit(self):
        with self.assertRaisesRegex(ValueError, "Uploaded Play bundle"):
            self.run_publish(upload_hash="f" * 64)
        self.assertEqual(self.requests[-1][0], "DELETE")
        self.run_publish(newer_file="apps/mobile/lib/main.dart")
        self.assertEqual(self.requests[-1][0], "DELETE")
        self.assertFalse(any(":commit" in url for _, url, _ in self.requests))

    def test_docs_only_changes_do_not_supersede_a_release(self):
        self.run_publish(newer_file="apps/mobile/README.md")
        self.assertIn(":commit", self.requests[-1][1])

    def test_rejects_rollback_and_existing_staged_release(self):
        for release, message in [
            ({"versionCodes": ["100002"], "status": "completed"}, "newer release"),
            ({"versionCodes": ["100000"], "status": "inProgress"}, "staged rollout"),
        ]:
            with self.subTest(release=release), self.assertRaisesRegex(ValueError, message):
                self.run_publish(release=release)
            self.assertEqual(self.requests[-1][0], "DELETE")
            self.assertFalse(any("/upload/" in url for _, url, _ in self.requests))

    def test_production_requires_approval_for_the_correct_environment(self):
        config = {"id": 42, "protection_rules": [{"type": "required_reviewers", "reviewers": [{"id": 12}]}]}
        self.metadata.update(package="in.dilki.mobile", track="production")
        self.write_metadata()
        with patch.dict(os.environ, GITHUB_REF="refs/heads/main"):
            with patch.object(publish, "request", side_effect=[config, [{"state": "approved", "environments": [{"id": 12}]}]]) as api:
                with self.assertRaisesRegex(ValueError, "no recorded production approval"):
                    publish.publish(self.directory)
                self.assertTrue(all(call.args[1].startswith("https://api.github.com/") for call in api.call_args_list))
            with patch.object(publish, "request", side_effect=[config, [{"state": "approved", "environments": [{"id": 42}]}]]):
                publish.require_production_approval()


if __name__ == "__main__":
    unittest.main()
