# M06, M07 and M08 implementation — 29 November 2026

## Delivery status

The core M06 recovery flow and mission-goal extension of M07 are implemented for the isolated wireless test app. Firestore rules are deployed to the existing `germanreminderapp` default Standard database in eur3. M06 still has the cost, retention and first-run offline gaps listed below, as well as physical-device recovery acceptance. No production bundle, publication, commit or push is included in this update.

M08 is partial. The owner has now selected verified email requests and on-demand operator cleanup on the free plan. Current source provides that request flow and an explicitly confirmed device-only cleanup action; public privacy/deletion pages are published. `ACCOUNT_DELETION_BACKEND_READY` remains false because it controls the unused automatic Functions route, not the manual email route. No paid backend or billing change is needed for the selected manual model. The already-built 1.0.17 (32) AAB predates this change and still has deletion disabled; do not mistake it for a build of the updated source. See `privacy/deletion-operator-guide.md`, `privacy/play-data-safety-review.md` and `privacy/publication.json`. M08 stays open for phone acceptance, a rebuilt artifact, accurate Play declarations and controlled optional-report delivery.

## Recovery model and conflict policy

- Account-owned documents live at `User/{uid}/cloudRecordsV1/{hash}`. Each normalized checkpoint has a kind, logical key, installation writer ID, Lamport revision, JSON payload and server timestamp. No email address or token is needed in these documents.
- Covered data: review scheduling, every saved review cursor, stable answer events and daily word goals; test questions/options/answers, paused active timer and results; mission attempts, progress and the independent daily mission goal; selected level and display name. Profile photos remain local. Existing personal words retain their separate Firestore path/migration.
- A local write atomically commits the visible checkpoint and persistent outbox. Upload retries keep the same identity. Server acknowledgment is required before Synced. Unuploaded work lost through uninstall cannot be recovered.
- First sign-in restores from the server before uploading local defaults. An existing installation can continue offline; a fresh offline installation waits for recovery. Malformed saved data produces a retry state and is preserved.
- Pages contain at most 50 records. Subsequent pulls use an inclusive server-time cursor, so records sharing a timestamp are not skipped. Local cursor and merged data commit together. The same account on another device pulls at sign-in, resume or Sync now; this is not a real-time shared session.
- Per-writer revisions prevent stale retries from replacing newer server checkpoints. Shared session conflicts retain the furthest submitted position; Lamport revision, writer and canonical payload break ties. Separate attempt IDs remain separate and can be resumed through Saved learning sessions. Review result counts reconcile with merged answer events when the session has complete event coverage.
- Stable answer IDs deduplicate daily review credit. Existing pre-M06 daily aggregates have no per-answer history: divergent old snapshots conservatively retain one whole daily baseline with the highest review total, rather than summing or mixing counters. This can undercount old divergent offline history; new answer events reconcile exactly.
- Missions credit one distinct scenario per saved local completion day. Replays remain in attempt history and first-choice accuracy, but do not inflate the daily mission target. Test timers preserve active elapsed time and pause while closed/backgrounded.
- Account changes dispose the old engine and guard reads, uploads and acknowledgments with the captured UID. Rules deny cross-account access. A server-owned deletion marker blocks further uploads from other installations.

## Limits and costs

Owner decision, 29 November 2026: keep current saving behavior for now. Cloud-write consolidation, pointer simplification and lifecycle flush optimization are deferred on [M06 #8](https://github.com/ShriramSundaram/legendary-octo-flutter/issues/8). Future work must cover normal exit/backgrounding as well as logout, while retaining per-answer durable local checkpoints and restart retries. Exit callbacks cannot be the only save trigger. No app code or existing records were changed for this backlog decision.

The client preserves up to 20,000 normalized logical records/outbox entries; initial restore rejects more than 40,000 physical writer documents rather than truncating silently. Review activity displays up to 400 active days and 5,000 recent legacy credit IDs; stable new answer events remain separately retained. Test result summaries display the latest 50, with checkpoints retained independently. Capacity errors preserve existing data and need a future archival policy before large-scale use.

Answer checkpoints typically update scheduling state, session and an answer event; the current-session pointer changes only when needed. Each upload uses a server transaction read/write, and deletion-lock rules may incur dependent reads. Initial restore reads the account's documents; later pulls fetch changed timestamp ranges. Reinstall and concurrent devices add reads. This reduces whole-account rewrites but is not a zero-cost or fixed-budget promise. Check Firebase Usage before broad rollout; no billing was enabled.

Outstanding M06 issue criteria: the ten-item budget of 40 reads/15 writes is not met by the current per-answer layout (roughly 30 document writes for ten online answers before extra pointer/goal writes). A measured SDK session and a more compact checkpoint design are still needed; transaction/rule reads must be reported separately. Thirty-day detailed-attempt compaction is also not implemented. The initial account recovery gate currently blocks a fresh offline sign-in from starting practice, although the vocabulary is bundled and existing restored accounts work offline. Add an explicit safe offline-first entry that preserves restore-before-upload behavior before claiming the issue's first-run airplane-mode acceptance. These are reasons to keep M06 open, not merely phone-test items.

## Optional telemetry

Usage statistics and crash diagnostics are independently off by default and controlled from Profile. Consent is stored per account on this device and reset/reapplied when accounts change. Advertising consent is denied, ad-ID collection disabled, and the Android AD_ID permission removed. No user ID, email, vocabulary, answers or exception messages are deliberately logged.

Allowed custom events: review_start/review_complete, mission_start/mission_complete, test_start/test_complete, reminder_open and sync_failure. Allowed fields are bounded counts and enumerated activity kinds. The allowlist also reserves onboarding_complete; no onboarding event is currently emitted. Start events count openings/resumptions, not unique sessions. Diagnostic reports contain a sanitized exception category and stack, without the original exception message. SDK-generated device/technical metadata still exists and must be reflected in privacy disclosures.

Google Analytics linking was verified through the Firebase project API on 29 November; billing is still disabled. Live Analytics/Crashlytics delivery remains unverified until an opted-in event/report is seen. A debug-only controlled diagnostic is available after opting in. Update the public privacy policy and Google Play Data Safety answers for actual cloud progress and optional telemetry before production rollout.

## Deletion backend — prepared, not deployed

`firebase.deletion.json` is deliberately separate from the normal Firestore deployment config. Prepared Functions require a recent authenticated session, matching confirmation UID and App Check. A server-owned job marks deletion, disables/revokes Auth sessions, recursively removes the user's Firestore tree and configured owned media prefixes, then deletes Auth last. Failures retain a sanitized retryable job. Local cleanup targets only the captured account and its safely identified app-owned photo files; gallery originals and other accounts are preserved.

Before enabling: owner authorization for Blaze, deployment/service permissions, budget alerts, job expiration/TTL policy, live retry/idempotency and account-switch tests, interrupted local-cleanup recovery, Data Safety/privacy review. The current backend tests cover the pure deletion worker and authorization; they do not demonstrate a deployed trigger or successful live deletion.

## Validation and phone acceptance

Automated Flutter coverage includes offline/restart recovery, outbox acknowledgment races, cursor rollback, two-device conflicts, deduplication, account switches, frozen test restoration, mission day/accuracy and consent/deletion failure behavior. The backend's five Node tests pass. Remote rules simulation passed 122 cases. Live REST checks using two disposable accounts passed owner write/restore, cross-account denials, monotonic revisions, bounded/incremental queries and the deletion lock; both disposable accounts were removed. Evidence is in `m06-rules-test-results.json` and `m06-cloud-smoke.json`.

Final compatible-SDK run: all 204 Flutter tests passed, targeted analysis reported no issues, and all 72 legacy rules simulations passed. Firebase SDK versions were selected to remain compatible with the existing Kotlin/Android toolchain. Interrupted runs caused by insufficient disk space are not counted as successful checks.

On German Reminder Test:

1. Sign in, wait for Synced, change each daily goal, answer some review/test/mission steps, then return home and wait for Synced again.
2. Close/reopen the app. Use Saved learning sessions and confirm each unfinished activity resumes with the submitted answers intact.
3. Practice offline, close/reopen, reconnect and Retry sync. Confirm the pending state becomes Synced and daily totals are not doubled.
4. For actual reinstall acceptance, use a disposable account/installation only after confirmed sync. Do not clear or uninstall the owner's Play app. Reinstall recovery and a second physical device remain acceptance checks; automated/live-REST tests do not replace them.
5. Switch between two accounts and verify separate goals/history. On a second device, verify separate attempts remain available and the same attempt follows the stated conflict policy.

No screenshots or emulator are used. The previously uploaded production 1.0.16 (31) bundle is preserved.

The isolated German Reminder Test APK was built, package-checked, installed wirelessly with Success and opened with Status: ok. Startup checks found no fatal crash or permission-denied marker. See `m06-wireless-candidate.json` for its hash and validation record. Version 1.0.16 (31) here is an isolated debug test build, not a new production release.
