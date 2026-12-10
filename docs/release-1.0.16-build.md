# German Reminder 1.0.16 (31)

Production bundle: `build/releases/1.0.16+31/app-release.aab`.
Google Play release notes: `docs/release-1.0.16-play-notes.txt`.
Build verification record: `docs/release-1.0.16-candidate.json`.

This update consolidates the reminder word and play/voice controls into the timer
card, gives login a keyboard-aware layout, clarifies the mission test flow, and
marks correct/incorrect replies with corrections in conversation history.
Signup validates input before contacting Firebase. Verification and password reset
now prevent repeated requests and explain cooldowns and email delivery status.
New accounts request their verification email explicitly on the verification page.

Validation: 180 Flutter tests passed; analysis of all 18 changed Dart source/test
files passed; approved offline vocabulary reconciliation passed. The release
verification record covers the actual signed bundle and packaged assets.

## Open items

The reported Ymail mailbox has not received authentication emails, although
Firebase accepted both app and direct server requests; a Gmail address did
receive emails. Exact delivery failure remains unknown. This release does not
claim to fix inbox delivery. The next investigation is Firebase email delivery
support or a configured SMTP sender with delivery logs.

M06 cloud progress recovery is still pending. Progress remains account-separated
on the device. The updated full test app was installed wirelessly; production
Play publication and final phone acceptance of the latest UI remain unconfirmed.

Credentials, private test settings, bundles and mapping files stay ignored.
This build does not publish to Google Play or commit/push source changes.

## Owner upload confirmation

On 29 November 2026, the owner confirmed uploading version 1.0.16 (31) to Google Play. Upload is owner-confirmed; review completion and production availability have not been independently verified.
