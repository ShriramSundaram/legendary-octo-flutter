# German Reminder 1.0.21 (36)

Production bundle requested on 10 December 2026, after the owner accepted the wireless test app.

## Files

- Bundle: `build/releases/1.0.21+36/app-release.aab`
- Play notes: `docs/release-1.0.21-play-notes.txt`
- Artifact size, SHA-256 and completed verification: `docs/release-1.0.21-candidate.json`
- R8 mapping, notes and verification report are archived beside the bundle.

## Changes since 1.0.20 (35)

- Refreshed signup page and explicit Continue with Google on signup and login; email/password remains available.
- Visible verb, infinitive meaning and tense inside grammar exercises, with a short Verb practice title.
- Authored English equivalents for all 120 bundled verbs across 4,760 personal forms, including complete revealed answers, examples and comparison tables. Unknown saved verbs receive an explicit unavailable message rather than a guessed translation.
- Correct English voice introductions for grammar, sentence tests, vocabulary tests, quick vocabulary checks and conversation tests, with separate saved-session prompts.
- Preserved German pronunciation, optional sound/voice preferences, saved progress and the existing Home layout. The rejected daily-plan experiment remains removed.

## Validation and release scope

The owner accepted Google signup/login, grammar changes and corrected audio on the separate wireless test app. All 287 Flutter tests passed before the production build. Artifact checks cover package/version, nondebuggable mode, signing continuity, approved content and icon, telemetry defaults, private debug-token exclusion, expected new features and absence of daily-plan code.

The production package remains `com.sundaram.germanreminder.app` and uses Play Integrity App Check. No private wireless defines are supplied to the production build. No screenshot, emulator, Play upload, publication, source commit/push, billing change or backend deployment is included.

## Existing follow-ups

Google login passed on the isolated debug app; the Play-distributed signing certificate still needs to match Firebase's production Google configuration. Test Google login from the Play build after upload. The local privacy-policy source includes the Google account disclosure; publishing that updated source and confirming Play Data Safety remain release-owner follow-ups.

Existing backlog remains: cloud write-cost/history compaction, first-run offline entry, physical reinstall/two-device recovery acceptance and opted-in telemetry delivery checks. This release does not mark those items complete.
