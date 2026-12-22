"""Shared branch, package and artifact rules for Android Play releases."""

import hashlib
import os
import re


TARGETS = {
    "refs/heads/dev": ("staging", "in.dilki.mobile.stg", "internal", "https://api-stg.dilki.in/v1"),
    "refs/heads/main": ("prod", "in.dilki.mobile", "production", "https://api.dilki.in/v1"),
}
MAX_VERSION_CODE = 2_100_000_000


def required(name):
    value = os.environ.get(name, "")
    if not value.strip():
        raise ValueError(f"Missing {name}")
    return value


def target():
    if required("GITHUB_EVENT_NAME") != "push" or os.environ.get("GITHUB_REF") not in TARGETS:
        raise ValueError("Play releases require a push to dev or main")
    return TARGETS[os.environ["GITHUB_REF"]]


def git_sha():
    sha = required("GITHUB_SHA")
    if not re.fullmatch("[0-9a-f]{40}", sha):
        raise ValueError("Invalid source commit SHA")
    return sha


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()
