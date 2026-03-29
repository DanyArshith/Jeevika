# Firestore Rules

## Source Of Truth

The repository keeps the Firestore rules in [firestore.rules](/d:/Projects/Flutter Project/Jeevika/firestore.rules).

## What The Rules Cover

The current rules are designed around:

- user profile access
- employer-owned job creation and updates
- worker-owned applications
- employer-side application status updates
- feedback and notification access controls

## How To Deploy

1. Open the Firebase console and select your project.
2. Go to Firestore Database.
3. Open the Rules tab.
4. Replace the current rules with the contents of `firestore.rules`.
5. Publish the changes.

If you use the Firebase CLI, you can also deploy from the project root after configuring Firebase locally.

## Before Publishing Rules

- Verify your document field names still match the app models.
- Test worker and employer flows in the Rules Playground.
- Confirm that new collections added in code are covered by rules.

## Recommended Test Cases

- A worker can create and read only their own applications.
- An employer can update the status of applications for their own job.
- A user can update only their own profile.
- Notifications are readable only by the intended receiver.
