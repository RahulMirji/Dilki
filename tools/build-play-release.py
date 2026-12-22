#!/usr/bin/env python3
"""Build a signed AAB from a clean runner and verify the actual upload artifact."""

import argparse
import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZipFile

from play_release import MAX_VERSION_CODE, git_sha, required, sha256, target


ROOT = Path(__file__).resolve().parents[1] / "apps/mobile"
ANDROID = "{http://schemas.android.com/apk/res/android}"


def private_write(path, contents):
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as out:
        out.write(contents)


def properties_value(value):
    if not value.isascii() or any(ord(char) < 32 for char in value):
        raise ValueError("Signing properties must be printable ASCII")
    return value.replace("\\", "\\\\").replace(" ", "\\ ")


def verify_bundle(bundle, tool, package, code, cert, firebase):
    subprocess.run([*tool, "validate", f"--bundle={bundle}"], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["jarsigner", "-verify", str(bundle)], check=True, stdout=subprocess.DEVNULL)
    signature = subprocess.check_output(["keytool", "-printcert", "-rfc", "-jarfile", str(bundle)], text=True)
    fingerprints = {
        hashlib.sha256(base64.b64decode(pem)).hexdigest()
        for pem in re.findall(r"-----BEGIN CERTIFICATE-----\s*(.*?)\s*-----END CERTIFICATE-----", signature, re.S)
    }
    if fingerprints != {cert}:
        raise ValueError("AAB upload certificate does not match the configured fingerprint")

    manifest = ET.fromstring(subprocess.check_output([*tool, "dump", "manifest", f"--bundle={bundle}", "--module=base"]))
    if (manifest.get("package"), manifest.get(ANDROID + "versionCode")) != (package, str(code)):
        raise ValueError("AAB package or version code does not match the destination")
    application = manifest.find("application")
    if application is None or application.get(ANDROID + "debuggable") == "true":
        raise ValueError("Expected a non-debuggable application")
    if package.endswith(".stg"):
        push = [
            service for service in application.findall("service")
            if any(action.get(ANDROID + "name") == "com.google.firebase.MESSAGING_EVENT"
                   for action in service.findall("intent-filter/action"))
        ]
        if not push or any(service.get(ANDROID + "enabled") == "false" for service in push):
            raise ValueError("Staging FCM service is not enabled in the AAB")
    with ZipFile(bundle) as archive:
        resources = archive.read("base/resources.pb")
        if firebase.encode() not in resources:
            raise ValueError("AAB Firebase project does not match the destination")
        for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
            for library in ("libapp.so", "libflutter.so"):
                archive.getinfo(f"base/lib/{abi}/{library}")
    return manifest.get(ANDROID + "versionName")


def build():
    flavor, package, track, endpoint = target()
    commit = git_sha()
    code = int(os.environ.get("PLAY_VERSION_CODE_OFFSET") or "100000") + int(required("GITHUB_RUN_NUMBER"))
    if not 0 < code <= MAX_VERSION_CODE:
        raise ValueError("Play version code out of range")
    out = Path(required("RUNNER_TEMP")) / "play-release"
    out.mkdir(mode=0o700)
    tool = ["java", "-jar", str(out.parent / "bundletool.jar")]
    cert = required("PLAY_UPLOAD_CERT_SHA256").replace(":", "").lower()
    if not re.fullmatch("[0-9a-f]{64}", cert):
        raise ValueError("Invalid PLAY_UPLOAD_CERT_SHA256")
    firebase = required("PLAY_FIREBASE_PROJECT")
    if not re.fullmatch(r"[a-z][a-z0-9-]{4,29}", firebase) or (
        (flavor == "staging" and firebase != "dilki-staging")
        or (flavor == "prod" and firebase in {"dilki-development", "dilki-staging"})
    ):
        raise ValueError("Firebase project does not match the release environment")
    defines = ROOT / f"env/{flavor}.json"
    config = json.loads(defines.read_text())
    if config.get("DILKI_FLAVOR") != flavor or config.get("DILKI_API_BASE_URL") != endpoint:
        raise ValueError("Dart defines do not match the release environment")

    client = base64.b64decode(required("PLAY_FIREBASE_ANDROID_CONFIG_BASE64"), validate=True)
    client_config = json.loads(client)
    if client_config["project_info"]["project_id"] != firebase or not any(
        item["client_info"]["android_client_info"]["package_name"] == package for item in client_config["client"]
    ):
        raise ValueError("Firebase client project/package mismatch")

    alias = required("PLAY_UPLOAD_KEY_ALIAS")
    store_password = required("PLAY_UPLOAD_STORE_PASSWORD")
    key_password = required("PLAY_UPLOAD_KEY_PASSWORD")
    key_bytes = base64.b64decode(required("PLAY_UPLOAD_KEYSTORE_BASE64"), validate=True)
    build_env = {key: value for key, value in os.environ.items()
                 if not key.startswith(("PLAY_UPLOAD_", "PLAY_FIREBASE_ANDROID_"))}
    build_env["GRADLE_OPTS"] = '-Dorg.gradle.jvmargs="-Xmx3G -XX:MaxMetaspaceSize=1G -XX:ReservedCodeCacheSize=256m"'
    created = []
    with tempfile.TemporaryDirectory(prefix="play-signing-", dir=out.parent) as private:
        signing = Path(private)
        keystore = signing / "upload.jks"
        private_write(keystore, key_bytes)
        props = {
            "storeFile": str(keystore), "keyAlias": alias, "storePassword": store_password, "keyPassword": key_password,
        }
        try:
            for path, contents in (
                (ROOT / "android/key.properties", "".join(f"{k}={properties_value(v)}\n" for k, v in props.items()).encode()),
                (ROOT / f"android/app/src/{flavor}/google-services.json", client),
            ):
                path.parent.mkdir(parents=True, exist_ok=True)
                private_write(path, contents)
                created.append(path)
            subprocess.run([
                "flutter", "build", "appbundle", "--release", "--no-pub", "--flavor", flavor,
                f"--dart-define-from-file={defines}", f"--build-number={code}", f"--split-debug-info={out / 'symbols'}",
                "-P", "kotlin.compiler.execution.strategy=in-process",
            ], cwd=ROOT, env=build_env, check=True)
        finally:
            for path in created:
                path.unlink()
        bundle = out / "app.aab"
        shutil.copyfile(ROOT / f"build/app/outputs/bundle/{flavor}Release/app-{flavor}-release.aab", bundle)
        version = verify_bundle(bundle, tool, package, code, cert, firebase)

        # Use the upload key to estimate the signed split download for a representative device.
        device = signing / "arm64-device.json"
        device.write_text(json.dumps({
            "supportedAbis": ["arm64-v8a"], "supportedLocales": ["en"], "screenDensity": 420, "sdkVersion": 35,
        }))
        store_file, key_file = signing / "store.pass", signing / "key.pass"
        private_write(store_file, (store_password + "\n").encode())
        private_write(key_file, (key_password + "\n").encode())
        apks = signing / "arm64.apks"
        subprocess.run([
            *tool, "build-apks", f"--bundle={bundle}", f"--output={apks}", f"--device-spec={device}",
            f"--ks={keystore}", f"--ks-key-alias={alias}", f"--ks-pass=file:{store_file}", f"--key-pass=file:{key_file}",
        ], check=True)
        size = subprocess.check_output([*tool, "get-size", "total", f"--apks={apks}", f"--device-spec={device}"], text=True)
        _, maximum = size.strip().splitlines()[-1].split(",")
    mapping = ROOT / f"build/app/outputs/mapping/{flavor}Release/mapping.txt"
    if mapping.is_file():
        shutil.copyfile(mapping, out / "mapping.txt")
    metadata = {
        "package": package, "track": track, "source_sha": commit, "version_name": version, "version_code": code,
        "bundle_sha256": sha256(bundle), "bundle_bytes": bundle.stat().st_size,
        "estimated_arm64_download_bytes": int(maximum), "firebase_project": firebase,
    }
    (out / "release.json").write_text(json.dumps(metadata, indent=2) + "\n")
    artifact = f"dilki-{flavor}-{code}-{commit[:8]}-{required('GITHUB_RUN_ATTEMPT')}"
    with Path(required("GITHUB_OUTPUT")).open("a") as output:
        print(f"artifact={artifact}\nsha256={metadata['bundle_sha256']}\nversion_code={code}", file=output)
    with Path(required("GITHUB_STEP_SUMMARY")).open("a") as summary:
        print(f"Signed **{package}** {version}+{code} from `{commit}`.", file=summary)
        print(f"Upload: {bundle.stat().st_size:,} bytes. Estimated ARM64 download: {int(maximum):,} bytes.", file=summary)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", nargs=6, metavar="VALUE", help="AAB BUNDLETOOL PACKAGE VERSION_CODE CERT_SHA256 FIREBASE_PROJECT")
    args = parser.parse_args()
    if args.verify:
        bundle, tool, package, code, cert, firebase = args.verify
        verify_bundle(Path(bundle), ["java", "-jar", tool], package, int(code), cert.replace(":", "").lower(), firebase)
        print("AAB validation passed")
    else:
        build()
