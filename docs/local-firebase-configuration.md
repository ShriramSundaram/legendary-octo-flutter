# Local Firebase configuration

Real Firebase client configuration, signing keys, service-account files and App Check debug tokens must stay outside Git. The local Android file `android/app/google-services.json` is ignored and is preserved when the index entry is removed.

For a working developer or production build, download the Android SDK configuration for `com.sundaram.germanreminder.app` from the Firebase project settings and place it at that path. Register the appropriate signing certificate for Google login. Release builds also require the existing ignored signing configuration and keystore.

CI copies `android/app/google-services.example.json` to that path only to compile debug APKs. Its project, API key and OAuth client are nonfunctional placeholders. CI APKs cannot authenticate with the production backend and must not be distributed as production releases.

The earlier repository history contains Firebase client configuration. Removing the current index entry does not rewrite that history. Firebase client identifiers do not grant administrative access; actual private signing keys, OAuth client secrets and service-account keys must never be checked in.
