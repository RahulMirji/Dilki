# Repository instructions for coding agents

Read and follow [rules.md](rules.md) before changing, building, installing, or distributing the mobile app. These rules apply to all coding agents and LLM-assisted work in this repository. Also follow any more specific `AGENTS.md` in the directory being changed.

The shared Android test APK targets 40–50 MB and must never exceed **50,000,000 bytes**. Use `infra/scripts/voice-local.sh build-apk`, which enforces the size check before replacing the download. A debug APK is not an acceptable final size-controlled handoff.

Preserve existing user changes, app data, account sessions, and release signing requirements. Verify the installed artifact and live backend state before diagnosing an unchanged screen as stale code.

For branch purposes, active working folders, merged calling work and preserved unfinished files, read [the branch context guide](docs/engineering/branch-context.md). Verify remote state before acting on its dated snapshot.
