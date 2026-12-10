# German Reminder 1.0.19 (34)

Production bundle requested by the owner on 2 December 2026. The owner will upload it to Google Play.

## Files

- Bundle: `build/releases/1.0.19+34/app-release.aab`
- Size: **52,697,103 bytes** (about 50.3 MiB).
- SHA-256: `3055c7750d9f9e05b08e15f4868f6c8cbe8ce43e6456781d53bc9164bed6a591`.
- Play release notes: `docs/release-1.0.19-play-notes.txt`
- Verification, exact byte size and SHA-256: `docs/release-1.0.19-candidate.json`
- R8 mapping, notes and a copy of the verification report are archived beside the bundle.

## Included changes

- Home offers separate actions for word practice, grammar, sentence tests and conversations, with direct saved-session continuation.
- 60 additional offline A2 words: 105 structured A2 entries and 233 A2 entries across the offline library.
- Each of the four B1–C2 grammar-pattern sections and six A1–C2 sentence tests now has 25 steps. Verb lessons retain their seven personal forms. The full learning catalog contains 690 lessons, 120 verbs and 5,010 steps/tasks.
- Grammar exercises state the intended English meaning before the German blank. Answer comparison ignores capitalization; alternate wording receives neutral guidance for the requested meaning. Assessment uses bundled answers without an AI service.
- The reminder card emphasizes the German word and meaning. Learners can choose a word and set a reminder from Home or word practice. Replacing an active word reminder requires confirmation.
- My Words explains how to add personal words and hear pronunciation. Completion actions return to Home.
- Existing account-private cloud recovery, goals and Profile privacy controls remain included. Account deletion uses the approved email-request and verified manual-cleanup workflow on the free plan.

The expanded practice material and A2 pack record AI-assisted project editorial review; they are not independently certified CEFR assessments. Existing content approval records remain separate from these expansion reviews.

## Validation

- 267 Flutter tests and 15 deletion-workflow/operator tests passed.
- Static analysis found no issues in 21 targeted release source/test files.
- Production verification passed for version/package/display name, nondebuggable manifest, absence of advertising-ID permission, signature and certificate continuity with 1.0.16 (31).
- Packaged asset counts and exact source hashes, the approved icon, all three AOT architectures, exclusion of private wireless App Check credentials, and disabled optional telemetry defaults were verified.
- Production uses Play Integrity. No wireless debug defines are supplied to the release build.

## Release scope and follow-ups

No Play upload, publication, Git commit/push, billing change or Functions deployment was performed. Build outputs and private local configuration remain ignored by Git. Earlier release archives are preserved.

The latest test app was installed on the phone on 1 December. Automated checks do not replace physical acceptance of the latest word-reminder delivery flow. The known 5–10 second reminder notification delay was not changed.

Existing follow-ups remain: physical reinstall/two-device cloud recovery reconciliation; opted-in Analytics/Crashlytics delivery; cloud-write cost/history compaction and first-run offline entry; Ymail authentication-email delivery; and the physical deletion email-composer check. The owner manages Play Data Safety and rollout; private Console answers were not inspected for this build.
