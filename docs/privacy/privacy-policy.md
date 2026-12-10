# German Reminder Privacy Policy

Developer: Shriram Sundaram<br>
Contact: [charmingshriram@gmail.com](mailto:charmingshriram@gmail.com)<br>
Android app: `com.sundaram.germanreminder.app`<br>
Last updated: 10 December 2026

German Reminder, previously named GermanReminder, helps you practise German words and real-life conversations and set study reminders. This policy explains account information, learning progress, optional measurement and your deletion choices. Features described below depend on the installed version; older versions may keep learning progress only on the device.

## Account and learning information

We use Firebase Authentication for email/password sign-in, verification and password recovery, and offer Google sign-in. It processes your email address, account identifier and authentication/security information. If you choose Google, Google provides authentication information and basic account details, which may include your name and profile picture, to Firebase Authentication. We do not request access to your Gmail messages, contacts or Google Drive files. Passwords are submitted to Firebase Authentication; the app does not add passwords to learning records or custom Analytics events. Account emails are used for sign-in and account-related communication, rather than promotional messages.

In versions with cloud recovery, we save learning information privately under your account in Cloud Firestore. This includes personal vocabulary, review schedules, submitted answers and ratings, saved review/test/mission positions and results, daily activity and goals, your chosen learning level and display name. These records allow progress to be recovered on another installation. Personal vocabulary and your display name are information you choose to provide. The bundled vocabulary can be used without adding personal words.

The app also keeps account-separated information and pending uploads on your device. Only information successfully uploaded can be recovered after uninstalling. Profile photos selected in the app are not uploaded by the app to Firestore or Firebase Storage. Your device's own backup settings can apply to local app data.

## Reminders and pronunciation

Study reminders are scheduled on your device using your notification permissions, selected timing and device time zone. A word shown in a notification may be visible on the lock screen according to your device settings. The app does not need your GPS location to schedule reminders.

Pronunciation uses the device's selected text-to-speech engine. Whether that engine uses a network connection depends on the engine and voice you select. Its handling of spoken text is governed by that provider's settings and policy. German Reminder does not record your voice or send voice recordings to Analytics.

## Optional usage statistics

In versions offering usage statistics, this option is off by default. You can enable or disable it in Profile under Privacy and diagnostics. Learning and cloud recovery work without opting in. Consent is saved for the account on the current device; a new installation requires a new choice.

When enabled, Google Analytics can receive events such as starting/completing reviews, tests and missions, opening reminders and encountering a sync failure. Our custom event fields are limited to an activity type and small numerical counts, such as the number of completed steps or correct test answers. We do not add your account email, Firebase account UID, personal vocabulary, submitted answer text, password or audio to these custom events.

The Analytics SDK can also collect app-instance identifiers, app/device and operating-system information, session/engagement information and approximate location derived from network information. These identifiers are pseudonymous, rather than anonymous. The app disables advertising storage, advertising-user-data consent, ad personalization and Analytics advertising-ID collection. We do not set an Analytics user ID or use these events to display ads in the app.

For the provider's description, see [Google Analytics data collection](https://support.google.com/analytics/answer/11593727) and [Google's privacy policy](https://policies.google.com/privacy).

## Optional crash diagnostics

Crash diagnostics are a separate, default-off choice in Profile. If enabled, Firebase Crashlytics receives technical crash/error information, installation identifiers and device/app details to help diagnose reliability problems. The app sanitizes reported Dart exception messages to a category and stack trace; it does not deliberately attach account emails, personal vocabulary, answer text, passwords or audio. Native SDK reports also contain technical information governed by Firebase's policies.

Disabling diagnostics stops the app's optional reporting and removes unsent Crashlytics reports. Disabling usage statistics resets the app's local Analytics data and stops our custom usage events. These controls do not retroactively erase every report previously received by Google. Provider retention and deletion mechanisms apply to previously submitted reports.

## Providers and security

Google/Firebase provides Authentication, Firestore, App Check, Google Analytics and Crashlytics. App Check and Play Integrity help detect requests from untrusted app installations and process technical app/device attestation information. These security services are separate from optional usage statistics.

The learning database is configured in Firestore's European `eur3` location. This does not mean all Authentication, Analytics, diagnostic, support-email or security processing takes place in that location. Google may process information in other countries under its service terms and safeguards. See [Privacy and Security in Firebase](https://firebase.google.com/support/privacy).

Firebase connections use encryption in transit. Account access rules restrict private learning records to the signed-in account. No security mechanism can eliminate every risk. We do not sell learning data or deliberately provide personal learning records for advertising. Providers' processing, and any disclosures required by law, are subject to their terms and applicable requirements.

## Retention and account deletion

We keep account information and cloud learning records while the account is in use, until verified deletion is completed, or where retention is needed to resolve a support/security matter. Displaying a limited history in the app does not mean older cloud records have already been erased. Retention and compaction of detailed learning history are being improved.

In versions with the updated request screen, Profile → Delete Account prepares a deletion email. All users can request deletion without installing or updating the app through our [account deletion page](delete-account.md). Email [charmingshriram@gmail.com](mailto:charmingshriram@gmail.com?subject=German%20Reminder%20account%20deletion%20request) from your registered email address. Do not send your password or verification codes. If you cannot access that address, contact support for ownership-verification steps.

Requests are verified and processed manually. Opening an email draft does not submit a request or immediately delete data. After verification, cleanup stops new learning uploads for that account, removes its personal words, saved learning records, schedules, results, goals and cloud preferences, and then removes the sign-in account. Support confirms completion. A minimal deletion marker containing the account identifier, a hash of the email address, processing status and timestamps is retained for retry and to prevent old installations recreating removed data. Completed markers are eligible for removal after at least 24 hours and are removed during manual maintenance. Failed requests remain tracked until resolved.

Support correspondence is used to verify and handle the request and any necessary follow-up. The operator removes the private local cleanup plan after the completed marker is removed. Optional Analytics data uses app-instance identifiers rather than your email or Firebase account UID, so an email-based account deletion does not automatically locate and erase every historical Analytics/diagnostic record. Previously collected technical reports and aggregated measurements follow the provider's retention and deletion mechanisms; contact support if you have identifiers needed for an individual request. We do not claim that resetting Analytics on a device deletes all historical reports.

An offline installation can still contain local cached information and reminders. We cannot remotely wipe a device that is not communicating with the service. Updated request screens offer a separately confirmed option to stop this account's reminders, remove local account data and sign out; this does not send a cloud-deletion request. You can also stop reminders and clear local app data or uninstall the app under your device settings. Device or account backups are controlled separately by your device/provider.

## Your choices and questions

You can change your profile preferences, withdraw optional usage/diagnostics consent, and contact support to request access, correction or deletion of account information. Parents or guardians who believe a child's information has been provided can contact the same address for review. The app does not perform age verification through the email/password form.

If this policy changes, the updated version will be posted here. Material changes to optional collection will also need an appropriate in-app choice before new collection is enabled. For questions, contact [charmingshriram@gmail.com](mailto:charmingshriram@gmail.com).
