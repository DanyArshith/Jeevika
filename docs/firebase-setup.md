# Firebase Setup

## Prerequisites

- Flutter SDK installed
- Firebase account
- Firebase CLI installed
- FlutterFire CLI installed

## Recommended Setup Flow

1. Create a Firebase project in the Firebase console.
2. Enable the services used by this app:
   - Authentication
   - Cloud Firestore
   - Firebase Storage
3. Enable the sign-in methods you need:
   - Email/password
   - Phone authentication if you want OTP login
4. Add your app platforms in Firebase.
5. From the project root, run:

```bash
flutter pub get
flutterfire configure
```

This generates `lib/firebase_options.dart` and platform-specific Firebase config files for your local environment.

## Files Intentionally Not Tracked

These files are ignored so each developer can use their own Firebase project:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `.firebaserc`

## Phone Authentication Notes

For web and local testing:

1. Enable Phone auth in Firebase Authentication.
2. Add `localhost` to authorized domains.
3. Configure test phone numbers in Firebase for development.
4. For production, verify your domain and reCAPTCHA settings in Firebase Authentication.

## Common Checks

- If Firebase initialization fails, rerun `flutterfire configure`.
- If phone auth fails on web, verify the authorized domains list.
- If Android or iOS auth behaves unexpectedly, make sure the generated config files match the current package or bundle identifiers.
