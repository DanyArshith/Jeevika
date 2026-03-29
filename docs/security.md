# Security Notes

## What Was Found

The repository previously included Firebase client configuration values in:

- `lib/firebase_options.dart`
- `android/app/google-services.json`

I did not find any committed service-account private keys or private key blocks in the current workspace scan.

## What Changed

- Firebase client config files are now ignored by Git.
- Local Firebase deployment state is ignored.
- Local editor files are ignored.

## Important Follow-Up

Because the Firebase client config was already pushed once, you should still treat it as exposed configuration.

Recommended next steps:

1. Review the API keys in Google Cloud Console.
2. Restrict the keys to the platforms and APIs your app actually uses.
3. Rotate them if GitHub alerts continue or if you want a cleaner reset.
4. Re-run `flutterfire configure` locally after any rotation.

## About Firebase API Keys

Firebase app API keys are client identifiers, not server secrets, so seeing them in a mobile or web app is normal. The real protection comes from Firebase Auth, Firestore rules, Storage rules, domain restrictions, and API key restrictions in Google Cloud.
