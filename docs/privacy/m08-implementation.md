# Free plan deletion and privacy delivery

Updated 29 November 2026. The owner selected verified support-email requests with operator cleanup, keeping Firebase on Spark. Public contact: **charmingshriram@gmail.com**. No Cloud Billing account, Functions deployment, paid Analytics plan or mailbox monitor was added.

## Delivered

- Profile → Delete Account now opens the manual request screen when the automatic-backend flag is false. Preparing an email opens an editable composer; the user must send it. Missing mail handlers have an explicit copy fallback. Preparing/copying does not delete or sign out an account.
- A separate, confirmed device-only action cancels this account's reminders, stops its sync engine, removes its local namespace and signs it out. It warns about unsynced progress and does not claim cloud deletion. Account-switch guards prevent clearing/signing out another active account.
- An Android method channel opens the mail composer and the two fixed public resources; no email is automatically sent by the app. Native Kotlin compilation passed without installing an app.
- The operator tool defaults to preview, pins project/database/UID, checks account email hash and Auth creation time, and requires both an exact UID and a verified-request assertion. It freezes uploads, removes all User descendants, verifies absence, then removes Auth. Retries, leases, nested/missing-parent records and completed-marker maintenance are handled. Plans remain ignored/private and are removed after eligible marker maintenance.
- The owner approved publication of the updated policy and external deletion-request page. Both are on the existing public policy repository's main branch at commit `ef2464d2d52c85b930ede39b951b89760a02c388`; anonymous reads match the approved content. The existing privacy URL is retained.
- A Play Data Safety worksheet describes required account/cloud data, optional Analytics/diagnostics, provider/sharing questions, deletion and local/SDK retention. It has not been submitted to Play Console.

## Public links

- [Privacy policy](https://github.com/ShriramSundaram/germanreminder/blob/main/privacy-policy.md)
- [Request account deletion](https://github.com/ShriramSundaram/germanreminder/blob/main/delete-account.md)

The main Flutter repository's source changes are uncommitted. Only the two approved public policy files were committed/published in the separate policy repository; build outputs, credentials, private plans and scratch were not committed.

## Validation

All **217 Flutter tests passed**, including request/copy behavior, 320px/200% text, explicit local cleanup and account-switch safety. All **15 Node deletion tests passed**. Targeted analysis of nine source/test files reported no issues. Android `:app:compileDebugKotlin` passed (247 tasks).

Live administrative REST validation used generated disposable accounts only. It checked read-only preview, nested/missing-parent records, exact cleanup, another account's survival, retry after Auth removal and eligible marker/private-plan maintenance. Fixtures were removed; no existing users were changed and no email was sent. See `m08-operator-smoke.json`. Actual service quota/permission failures were simulated in pure tests rather than induced in the live project.

Analytics is linked to property `566193904`, and billing is disabled. Current credentials returned 403 for event/realtime/retention reports, so live event delivery and property retention duration remain unverified. The app's optional event and diagnostic collection are off until consent. Custom events use only activity kinds/counts, while Google SDKs can add instance identifiers and technical/session/coarse-location data after opt-in. Neither linking Analytics nor the selected manual deletion model requires a paid Analytics plan.

## Before releasing the app changes

1. Enter the published external deletion-request URL and accurate collection/sharing answers in Play Console using `play-data-safety-review.md`; check actual Analytics sharing/retention and target-audience settings.
2. Check native mail composition, copy fallback, public links, device-only cleanup and account isolation on the phone. This requires a fresh test installation because the prior one was uninstalled. No screenshots are required.
3. Build a new release artifact. The existing signed **1.0.17 (32)** bundle predates this email-request implementation and still has deletion disabled. Its archived verification report remains valid for that binary; it is not evidence that the new source is packaged.
4. Verify an opted-in Analytics event and a controlled diagnostic before closing the remaining M08 measurement criteria. `onboarding_complete` is still reserved but not emitted.

The automatic Functions code remains prepared as a future alternative and ignores manual-mode jobs. Do not enable its readiness flag or deploy it under the current free-plan decision. The operator guide describes how to process each verified request on demand and maintain completed markers after at least 24 hours.
