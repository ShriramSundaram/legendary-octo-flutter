# Signup refresh and Google sign-in

Requested 10 December 2026. Signup now follows the welcome/login styling: light violet background, book icon, concise heading, Google button, email/password/confirmation fields and a clear return-to-login action. The form scrolls when the keyboard opens and supports enlarged text.

## Authentication

- `google_sign_in` 7.2.0 supplies the native account picker. Initialization is awaited and shared; failed initialization can be retried.
- After a user explicitly taps Continue with Google, the ID token is passed to Firebase Authentication using `GoogleAuthProvider.credential`. Only successful Firebase authentication opens the account gate. Web uses Firebase's Google popup.
- Firebase owns user creation and existing-account handling. This code does not create, overwrite, merge or delete Firestore profile/progress records. Existing account/provider conflicts direct the learner to their original login method.
- Cancellation preserves the form without an error or false success. Concurrent Google/email requests are disabled. Error messages do not expose tokens, account details or backend errors.
- Google is available on both signup and login. Returning from signup opens login directly. Email registration retains the explicit email-verification step; Google enters the existing verification/account gate.
- No automatic/lightweight Google authentication, Gmail/Contacts/Drive access, extra API authorization scopes, billing change or backend Functions were added. Firebase logout remains authoritative; opening the app does not silently reauthenticate through Google.

## Firebase configuration

The owner enabled Google in Firebase Console during this task. A read-only check confirmed `google.com` enabled with an OAuth client and secret. The old Android SDK config contained a different web client. A fresh SDK config was downloaded with Firebase CLI and applied after verifying the project, package and Firebase App ID were unchanged. A subsequent check confirmed the local web client matches the enabled provider. Downloaded config backups remain in ignored local storage; no OAuth secret was copied into the app.

Google's native requirements include the correct package, web OAuth client and signing-certificate registration. The project currently reports one SHA-1 and one SHA-256 certificate for the production Android app. This does not establish that the Play signing certificate or every debug/test certificate is registered. Verify the certificate used for the actual distributed build before rollout.

The isolated wireless test app now has its own Firebase Android registration for `com.sundaram.germanreminder.wirelesstest`, matching debug SHA-1/SHA-256 fingerprints, Android OAuth client and refreshed private SDK config. Its private App Check debug token was registered for that app and a direct token exchange was accepted. Production Firebase app registration, production SDK config and billing were not changed during this wireless setup.

## Validation

21 signup/login/widget tests passed, including blank-email Google entry, busy state, cancellation, errors, password validation, navigation, keyboard layouts and normal/doubled text scale. Static analysis passed for eight affected source/test files. Android debug compilation passed; after refreshing the config, the final rebuild also passed and generated Android Google OAuth resources match the refreshed web client. Build and config checks are recorded in `build/signup-google-android-final-build.log`, `build/signup-google-firebase-check.json` and `build/signup-google-verification.json`.

Real native account selection, successful Google sign-in, Google sign-out/re-entry and existing-email-account UID/progress continuity still require a phone check. No screenshot or emulator is needed.

On 10 December, the isolated wireless APK built successfully, its packaged signup text/logo and generated Google resources were verified, and it was installed with `adb install -r` on the paired phone. Cold launch succeeded. APK SHA-256: `1bb6f926f410ab2c5ffcd926726667be4317ba754afbebe5695fd4d41066e7a9`. The Play-installed app was not replaced or uninstalled. Google account acceptance remains for the owner to perform.

The owner subsequently reported the phone test looked fine and was tested. Record Google signup/login acceptance as owner-passed on 10 December 2026. No separate two-device recovery or existing-email UID comparison was recorded by that reply.

The subsequent daily-plan/Home experiment was rejected by the owner and removed. The previous Home layout and normal session/sync paths are restored; the signup refresh and Google login remain. Rollback validation passed 274 Flutter tests, 124 existing security-rule tests and static analysis of 17 files. The rebuilt test APK was checked to retain Google signup and exclude daily-plan code. Existing learning answers and progress are preserved; no cloud data cleanup was performed. Future Home changes should follow an agreed UI/UX structure before implementation.

The local privacy-policy source now describes basic Google account information and excludes Gmail/Contacts/Drive access. This task does not publish that source to the public policy repository, upload a release, submit Play forms, commit or push changes. The earlier 1.0.20 (35) AAB predates this change.

References: [Firebase Flutter Google authentication](https://firebase.google.com/docs/auth/flutter/federated-auth), [official Android plugin setup](https://pub.dev/packages/google_sign_in_android), [Google sign-in logo source](https://developers.google.com/static/identity/images/g-logo.png).
