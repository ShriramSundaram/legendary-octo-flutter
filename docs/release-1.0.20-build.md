# German Reminder 1.0.20 (35)

Production bundle requested on 2 December 2026. This release adds the final welcome screen to the changes already included in 1.0.19 (34).

## Files

- Bundle: `build/releases/1.0.20+35/app-release.aab`
- Verified size: **52,636,386 bytes** (about 50.2 MiB).
- SHA-256: `50399153691af47e26a19857b34c889e1f4c79ecfd8684692599e45787f3131d`.
- Play notes: `docs/release-1.0.20-play-notes.txt`
- Verification, exact byte size and SHA-256: `docs/release-1.0.20-candidate.json`
- R8 mapping, notes and verification report are archived beside the AAB. Earlier release archives are preserved.

## Welcome screen

**Bring your German to life.**

Discover new words, make sense of grammar and build sentences for real-life conversations.

The single scrollable welcome screen replaces the old slideshow with three colored steps: Choose your practice; Complete an activity; Finish and come back. It covers all four learning areas, with separate Create an account and Log in actions.

All learning content, Home actions, saved-session navigation and word-focused reminder changes documented in `docs/release-1.0.19-build.md` remain included.

## Validation and scope

The five current welcome/login widget checks cover login navigation, signup navigation and small-screen layouts at normal and doubled text scale. Static analysis covers the welcome widget, onboarding integration and layout test file. The earlier 1.0.19 baseline passed 267 Flutter tests and 15 deletion-workflow tests; those full suites were not rerun for this welcome-only change.

Production verification passed for package/version, display name, signature continuity, nondebuggable manifest, optional telemetry defaults, absence of advertising-ID permission, packaged content hashes, approved icon, three AOT architectures and exclusion of private wireless credentials. See the candidate report for completed artifact verification.

No screenshots or emulator were used. The final welcome has not been installed on the physical phone. No upload, publication, source commit/push, billing change or backend deployment is part of this build. Existing follow-ups documented for 1.0.19 remain open; the owner manages Play Data Safety and production rollout.
