# German Reminder 1.0.17 (32) — release candidate

Requested 29 November 2026. Release notes: `docs/release-1.0.17-play-notes.txt`.
Verified artifact: `build/releases/1.0.17+32/app-release.aab`.
Size: 52,224,008 bytes. SHA-256: `5937395f21e82e58a81f3aa402d247ef024244628f088106d20113e2107071ce`.

## Included

- One compact Home Learning goals card, with Words and Conversations selectors.
- Separate conversation targets and expandable activity, corrections and review links.
- Cloud status, sync controls and Saved learning sessions moved to Profile; resume synchronization remains app-wide.
- Account-private recovery of review schedules, daily goals, saved review/test/mission checkpoints and test results, with a durable local outbox and server-confirmed Synced state.
- Optional, consent-controlled usage statistics and diagnostics, off by default. Analytics is linked; report delivery still needs controlled verification.
- Responsive goal controls, including a scrollable mission-goal picker at enlarged text sizes.

Grammar and Sentence formation are future categories, not features included in this candidate. Cloud-write consolidation remains explicitly deferred in M06; no save-on-exit-only behavior was introduced.

## Production rollout hold

**Built candidate does not mean production-ready.** Account deletion is currently disabled because the prepared Functions backend is intentionally undeployed under the owner's free-plan constraint. Do not enable the build-time readiness flag without a working, accepted backend. Billing was not enabled and Functions were not deployed as part of this build request.

Resolve the complete account/data deletion path and review the public privacy policy and Play Data Safety declarations for cloud progress and optional telemetry before production rollout. Firebase accepting a write is not evidence that the entire privacy milestone is complete.

Other open checks: physical reinstall/two-device recovery acceptance, controlled Analytics/Crashlytics delivery, M06 upload-cost budget and history compaction, and safe first-run offline entry. The reported Ymail authentication-email delivery issue also remains unresolved.

## Validation

All **208 Flutter tests passed** on the release source. Targeted Home/Profile/cloud analysis previously reported no issues. Offline vocabulary reconciliation matched all 1,060 original source positions to 1,059 bundled entries and the owner-approved hashes. Cloud rules and live disposable-account checks are recorded separately in the M06 evidence files.

The release-only Crashlytics mapping task exposed an incompatible Google Services plugin (4.4.0). It was updated to 4.4.1, the minimum required by Crashlytics Gradle plugin 3; Dart source was unchanged by this build fix. Only a subsequent successful signed build counts as the release artifact.

The signed AAB passed production package/version, nondebuggable manifest, upload-certificate comparison, signature, packaged-content/approved-icon, optional-telemetry-default-off and private-debug-token exclusion checks. Bundle, mapping, notes and verification report are archived together under `build/releases/1.0.17+32`. Evidence: `docs/release-1.0.17-candidate.json`. Build succeeded after the Google Services plugin fix; no publication was performed.

The earlier uploaded 1.0.16 (31) bundle is preserved. Credentials, AABs, mapping files, local tools and scratch remain ignored. No Play upload/publication, git commit or push is authorized by this build request.
