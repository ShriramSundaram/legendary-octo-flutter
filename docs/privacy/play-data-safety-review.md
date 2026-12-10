# Google Play Data Safety review

Prepared 30 November 2026 against release 1.0.18 (33). This is the owner's submission worksheet, not an already-submitted Console declaration. The new release includes the free-plan email-request deletion flow, cloud learning recovery and Grammar/Sentence formation progress.

## Public resources

The approved policy is at `https://github.com/ShriramSundaram/germanreminder/blob/main/privacy-policy.md`. The approved public support contact is **charmingshriram@gmail.com**. A retrieved Google Play public snapshot dated August 2025 still displays No data collected; that cached snapshot does not establish the current private Console answers. Review the actual declaration for this release.

Both prepared pages were approved by the owner and published together to that repository at commit `ef2464d2d52c85b930ede39b951b89760a02c388`. Anonymous reads match the approved content. Use `https://github.com/ShriramSundaram/germanreminder/blob/main/delete-account.md` for the external deletion-request URL. The native email action still needs a physical-phone check. No Play Console form has been submitted by this work.

## Data collection worksheet

| Play category | Actual handling | Control and purpose |
| --- | --- | --- |
| Personal info — email address | Firebase Authentication; optional support/deletion correspondence | Required for email/password accounts; account management and security. The app does not use account email in custom Analytics events. |
| Personal info — user IDs | Firebase UID for private account records; installation identifiers used by Firebase security/optional SDKs | Core account/security IDs are required. Analytics/Crashlytics installation IDs are governed by their separate opt-ins. Do not declare all identifiers optional merely because Analytics is optional. |
| Personal info — name | Display name, cloud-saved when provided | Optional user-provided profile preference; app functionality. |
| App activity — app interactions | Reviews, test and mission answers/positions/results, Grammar reviewed-form acknowledgements, Sentence formation answers/results, schedules, daily totals/goals; optional usage events | Cloud progress is core functionality in this version. The same broad category also has optional Analytics use, so do not mark the whole category optional if any distributed version requires its collection. |
| App activity — other user-generated content | User-added vocabulary | Optional content supplied by the learner for app functionality. |
| Approximate location | Google Analytics can derive coarse location from network information when optional usage collection is enabled | Optional Analytics. No GPS permission is used for reminders. Review any other SDK/security uses separately. |
| App info and performance — crash logs, diagnostics | Crashlytics technical reports and installation/device information | Optional Crash diagnostics; analytics/reliability. Review Google's SDK disclosure, including SDK-generated data, rather than only Dart event fields. |
| Device or other IDs | App-instance/Firebase installation/Crashlytics identifiers according to SDK usage | Account/security functionality and optional measurement; required/optional answers must reflect all collected variants. Advertising consent and app Analytics advertising-ID collection are disabled. |
| Photos and videos | Profile images remain in local app/selected-image storage; app does not upload them to Firebase | On-device processing does not itself mean off-device collection. Device backups are separate. |
| Audio files | No microphone recording/upload implementation | Pronunciation passes text to the device TTS engine, which may use its own network voice service. Verify the selected engine's behavior before claiming that all text processing is offline. |
| Financial information | No in-app payment-card collection in current code | Any app-store purchase is handled separately by Google Play; do not invent in-app billing features. |

Collection means transfer off the device, including SDK processing. Data kept in Firestore is not ephemeral. Use App functionality/Account management/Fraud prevention and security where they match the actual feature; use Analytics for optional measurement. Do not select Advertising/marketing for this implementation.

## Sharing and identifiers

Do not blindly copy No data shared. Google Play has a service-provider exception for processors acting solely on the developer's instructions. Check the actual Google Analytics data-sharing/product settings, enabled integrations and TTS-provider behavior before deciding whether each transfer qualifies. App advertising-consent flags alone do not prove every Console/provider setting.

The app does not set an Analytics user ID or add Firebase UID, email, personal word text, raw answers or audio to custom events. Analytics remains pseudonymous because SDK instance identifiers and technical data are collected after consent. The actual event list is review_start/review_complete, mission_start/mission_complete, test_start/test_complete, reminder_open and sync_failure. `onboarding_complete` is reserved but not emitted. Custom parameters are only enumerated activity kind and counts from 0 to 100.

## Security and deletion answers

- Firebase connections use HTTPS. Confirm this remains true for every added SDK and external service before checking the all-data-encrypted-in-transit answer.
- In-app deletion requests use the Profile entry and an editable email composer/copy fallback. The user must send the email; opening a composer is not server acknowledgment or completed deletion.
- The external request page must remain usable without reinstalling the app. Requests must actually be verified and processed, including Firestore subcollections and Auth; a support address alone is not evidence cleanup happened.
- The operator workflow disables/revokes the account, freezes uploads with a server-owned marker, deletes account documents, verifies no documents remain, then deletes Auth and confirms its absence. Retries use the same account-bound plan. No real user deletion is part of feature verification.
- Completed deletion markers are manually removed after at least 24 hours and verification that Auth/data are absent. No TTL service or paid Functions deployment is used for this route. Local offline caches and SDK-report retention are disclosed separately.

## Still to verify before submission

1. Public resources and the approved support address are published and anonymously checked; enter the deletion URL in Play Console.
2. On a test phone, check Prepare deletion email, editable subject/body, no-mail-app copy fallback, privacy/help links and large text. Do not send a real deletion request during UI testing.
3. The real operator integration passed nested/missing-parent records, retry after Auth removal, another account's survival and eligible marker/plan maintenance using disposable accounts, all removed. Permission/quota failure behavior is covered with pure fixtures; a real service outage was not induced. Never use an owner's real account for a destructive demonstration.
4. Confirm the latest app-data behavior across every version still distributed by Play; the Data Safety form describes their combined collection.
5. Inspect Analytics sharing/retention settings and verify one opted-in event and controlled diagnostic. Current API access confirms property linkage but returned 403 for reports and retention, so no event count or retention duration has been asserted.
6. Confirm target audience/age selections and corresponding disclosures with the owner. The sign-up form does not verify age.

## Primary references

- [Google Play Data Safety requirements](https://support.google.com/googleplay/android-developer/answer/10787469)
- [Account deletion requirements and email request options](https://support.google.com/googleplay/android-developer/answer/13327111)
- [Firebase Android SDK disclosures](https://firebase.google.com/docs/android/play-data-disclosure)
- [Firebase privacy and report retention](https://firebase.google.com/support/privacy)
- [Google Analytics default data](https://support.google.com/analytics/answer/11593727)

Analytics and Crashlytics are no-cost products. Firebase billing is currently disabled; the automatic Functions backend remains undeployed. The manual route uses the existing free-plan Firestore/Auth resources and their quotas, not a paid subscription.
