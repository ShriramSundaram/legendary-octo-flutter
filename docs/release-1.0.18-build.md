# German Reminder 1.0.18 (33) — signed release bundle

Built and verified 30 November 2026 after the owner confirmed the installed A1–C2 expansion works and requested the final release build.

- Bundle: `build/releases/1.0.18+33/app-release.aab`
- Size: **52,596,622 bytes** (~50.2 MiB).
- SHA-256: `8bbe306ff80055ae2b6ba990b6e320a4869bc4d83d2833deef296f90a6dba8bb`.
- Release notes: `docs/release-1.0.18-play-notes.txt` (368 characters inside the language wrapper).
- Verification: `docs/release-1.0.18-candidate.json`.
- R8 mapping and a copy of the notes/report are archived beside the AAB. Earlier 1.0.16 (31) and 1.0.17 (32) archives are preserved.

## Included

120 distinct verbs across A1–C2, conjugation tables, pronunciation, guided typing, progressive tenses/moods and separate Sentence formation tests. The packaged learning catalog contains 690 lessons and 4,820 form steps/test tasks. The accepted content is published against the exact review digest in `tools/learning-activities-approval.json`; this is owner release approval, not independent CEFR certification.

The release also includes account-private cloud recovery and saved-session access, separate learning goals, Profile sync/privacy controls and the approved free-plan email-request/manual-cleanup account-deletion flow. Optional Analytics and Crashlytics remain off until the learner opts in. Public privacy and deletion-request pages were published previously with the approved support email.

## Validation

- **234/234 Flutter tests passed** on the release source.
- **15/15 deletion-workflow/operator tests passed**.
- Static analysis found no issues in 17 targeted learning/privacy/recovery source and test files.
- Production package `com.sundaram.germanreminder.app`, display name German Reminder and version 1.0.18/33 verified.
- Signature verified; upload certificate matches the previously uploaded 1.0.16 bundle.
- Production manifest is nondebuggable. Optional telemetry defaults are false.
- ARM32, ARM64 and x86_64 AOT libraries are present. Saved private wireless App Check tokens are absent from them. Production uses the existing Play Integrity configuration.
- Packaged content matches the owner-approved hashes, including the new published catalog; the approved icon matches.
- Generated bundles, credentials and local build tools remain ignored. No source commit or push was requested.

## Before production rollout

Review/update the actual Play Data Safety answers for cloud progress and optional telemetry using `docs/privacy/play-data-safety-review.md`. The public listing snapshot available to this work is dated and cannot establish the owner's current private Console answers. This build did not submit that form, upload the AAB or publish the release.

Deletion uses the owner-approved **email request → verified manual cleanup** workflow. Billing was not enabled and Functions were not deployed. The operator must process verified requests; this is not automatic server deletion. A physical email-composer/deletion request check has not been recorded.

Existing follow-ups remain: physical reinstall/two-device recovery reconciliation; opted-in Analytics/Crashlytics delivery verification; cloud-write cost/history compaction and first-run offline entry; the reported Ymail authentication-email delivery case. The owner's latest phone acceptance covers the learning expansion and does not silently close these separate checks.

The older 1.0.17 archive predates the current learning and email-request work. Use **this 1.0.18 (33) bundle** for the new release.
