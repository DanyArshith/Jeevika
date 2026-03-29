# Jeevika Overview

## Product Summary

Jeevika connects workers and employers through a lightweight mobile-first job platform. Workers can browse jobs, apply quickly, and maintain a profile. Employers can post openings, review applicants, and track hiring activity.

## Core User Flows

### Workers

- Create an account and complete a profile
- Browse available jobs
- Filter jobs by category and nearby location
- Apply for suitable jobs
- Track application status
- View feedback and profile information

### Employers

- Create an employer account
- Post new jobs
- Review incoming applications
- View worker profiles
- Accept or reject applicants
- Leave worker feedback after completed work

## Main Building Blocks

- Authentication and onboarding
- Job listing and discovery
- Application tracking
- Applicant review workflow
- Notifications
- Voice and accessibility helpers
- Location-based filtering

## Backend Model

The app uses Firebase for authentication and data storage. The current ruleset is centered on these collections:

- `users`
- `jobs`
- `applications`
- `feedbacks`
- `feedback`
- `notifications`

## Notes For Contributors

- Firebase configuration is project-specific and should be generated locally.
- Package identifiers still use the existing `com.example.connect` baseline in native platform files. If you plan to rename the bundle ID, do it as a separate coordinated change with Firebase reconfiguration.
