# Jeevika

Jeevika is a Flutter job marketplace that helps workers discover nearby opportunities and lets employers post jobs, review applicants, and manage hiring activity from a single app.

## Highlights

- Worker and employer authentication flows
- Job posting and job discovery
- Location-aware job browsing
- Applications and applicant management
- Worker profiles, ratings, and feedback
- Firebase-powered backend with Firestore rules
- Flutter support for Android, iOS, web, desktop, and macOS targets

## Tech Stack

- Flutter
- Dart
- Firebase Auth
- Cloud Firestore
- Firebase Storage
- Provider
- Geolocator

## Project Structure

```text
lib/
  main.dart                  App bootstrap
  models/                    Core job, user, application, and feedback models
  providers/                 App state for auth, jobs, applications, and notifications
  screens/                   Worker and employer screens
  services/                  Firebase, location, and voice helpers
  theme/                     Shared design tokens and themes
  widgets/                   Reusable UI components
docs/
  overview.md                Product and feature overview
  firebase-setup.md          Firebase and FlutterFire setup steps
  firestore-rules.md         Firestore rules guidance
  security.md                Repository security and secret-handling notes
```

## Getting Started

1. Install Flutter and confirm `flutter doctor` is clean enough for your target platform.
2. Install dependencies with `flutter pub get`.
3. Set up Firebase for your own project by following [docs/firebase-setup.md](/d:/Projects/Flutter Project/Jeevika/docs/firebase-setup.md).
4. Review and deploy the Firestore rules in [docs/firestore-rules.md](/d:/Projects/Flutter Project/Jeevika/docs/firestore-rules.md).
5. Run the app with `flutter run`.

## Documentation

- [Overview](/d:/Projects/Flutter Project/Jeevika/docs/overview.md)
- [Firebase Setup](/d:/Projects/Flutter Project/Jeevika/docs/firebase-setup.md)
- [Firestore Rules](/d:/Projects/Flutter Project/Jeevika/docs/firestore-rules.md)
- [Security Notes](/d:/Projects/Flutter Project/Jeevika/docs/security.md)

## Repository Notes

- Firebase client config files are intentionally ignored so contributors can use their own Firebase project.
- `firestore.rules` remains tracked because it is part of the deployable project configuration.
- Local editor settings and Firebase deploy cache are ignored to keep the repo clean.

## Status

This repository contains active in-progress feature work. Before publishing releases, run the usual project checks such as `flutter analyze` and `flutter test`.
