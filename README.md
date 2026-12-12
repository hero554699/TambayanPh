# TambayanPH: Project Brief for AI Coding Assistant


## 1. What this project is

TambayanPH is a mobile app (Android first) for discovering and sharing hangout spots: study hubs, cafes, late-night places, and private 'secret hideouts' shared by invite. It is a student capstone built by one developer. Users sign in, see spots on a map, add their own spots, leave reviews, check the live crowd 'vibe', and get directions.

Tagline from the design: 'Good company. Great hangouts.' Tone is friendly and Filipino-casual (e.g. 'Tara, join us!', 'Your people are right here.').


## 2. How you (the AI coding assistant) should work

- Work in SMALL steps. One feature or one file group at a time. Do not build things that are not asked for.
- NEVER modify the existing auth code (lib/features/auth/) unless explicitly told to. If a change would touch it, stop and ask.
- Match the attached Figma screenshot for layout, copy, and states. If something is not in the design, keep it simple and use the design system below.
- Always include loading, empty, and error states. Wrap every Firestore and async call in try/catch (catch FirebaseException specifically) and show a SnackBar on success or failure.
- Validate all form input. Never rely on UI hiding for security: Firestore rules are the real protection.
- When finished, list every file you created or changed and tell me how to test it on a real Android device.
- If a requirement is unclear, make the simplest reasonable assumption, state it in one line, and continue.


## 3. Tech stack and constraints

| Item | Decision |
|---|---|
| Framework | Flutter (Dart, null-safe), Material 3 |
| State management | Riverpod (flutter_riverpod). Providers live in each feature's providers/ folder |
| Backend | Firebase: Authentication (email + Google), Cloud Firestore. Storage only if the free plan allows; otherwise Cloudinary |
| Map | flutter_map + latlong2 with OpenStreetMap tiles (no billing). NOT google_maps_flutter |
| Location | geolocator |
| Directions | maps_launcher (opens Google Maps or Waze) |
| Sharing | share_plus (invite links) |
| Target device | Real Android phone. iOS is out of scope |
| Budget | Free tiers only. Avoid anything that requires Firebase Blaze or Cloud Functions |
| Git | Branch per feature, merge to main when it works on a device |


## 4. Design system (from the Figma file)

Use these exact values. Put them in one theme file (lib/core/theme/app_colors.dart and app_theme.dart) and never hard-code colors in widgets.

| Role | Name | Hex |
|---|---|---|
| Primary | Dagat Teal | #2F7F7A |
| Secondary | Mangga Peach | #F4B57E |
| Tertiary | Dapithapon Lilac | #6E5BB0 |
| Background | Cream | #FAF7F2 |
| Cards | White | #FFFFFF |
| Text | Ink | #1F2A29 |
| Subtext | Mist | #5B6866 |
| Primary tint (chips, cards) |  | #D7ECE9 |
| Secondary tint |  | #FCE8D5 |
| Tertiary tint |  | #E9E4F5 |

**Vibe status colors** (pill background, pill text, dot):

| Status | Background | Text | Dot |
|---|---|---|---|
| Chill | #D5EBDD | #1F5A3B | #3E9B6B |
| Moderate | #FBEBC4 | #6B4A00 | #E0A82E |
| Packed | #F8D9D2 | #8A2E1B | #D2553F |

**Night-owl theme (dark):** background #1F2A29, lighter teal for pins on dark #4FB0A8. Used after 6 PM (Could-have).

**Visual style:** rounded cards and chips, soft tints, large friendly headings, teal primary buttons with white text, peach for secondary actions (e.g. 'Vibe check'), lilac for secret hideout features. Font in the design looks like Nunito or similar rounded sans.


## 5. Figma screens already designed

The attached screenshot shows the full Figma board. Screens that exist:

- **Auth:** Welcome, Login, Login validation errors, Sign up, Forgot password, Reset password, Success ('You're home').
- **Map:** Default, Spot selected (bottom card with 'Get directions' and 'Vibe check'), Filter sheet, Explore list, Location permission, Night map.
- **Add spot:** Pin your spot (map step), Tell us about your spot (public), Tell us about your spot (secret hideout, lilac), validation errors, 'Spot shared' success, 'Hideout saved' with invite link.
- **Spot management:** Edit spot, Archive confirmation dialog, Profile with Archived spots tab (with Restore and Delete forever), empty archived state, Delete forever confirmation.

**Not designed yet:** Vibe check submit and 'too far away' state, secret hideout join screen, report dialog, onboarding, main profile screen, barkada session pins. Review detail, write, edit, empty, and report-sheet designs are also on the board.


## 6. Roadmap: sprints and current status

The project follows Scrumban with 1-week sprints. Scope tiers: Must have, Should have, Could have. Order and status below:

| # | Sprint | Status | Notes |
|---|---|---|---|
| 1 | Foundations and Auth | DONE | Login, register, logout, Google sign-in. Do not touch. |
| 3* | Spots CRUD (list version) | DONE | Built first for the lab exam. See section 7. |
| 2 | Map and location (OSM) | DONE | Map tab, user location, spot markers, list view and location picker. |
| 4 | Spot detail, filters, distance, directions | IMPLEMENTED, needs device verification | Haversine distance, tag and category filters, open-now and maps app handoff. |
| 5 | Reviews and photos | IMPLEMENTED, needs device verification | Review CRUD, 1–5 stars, live spot average, optional photo upload. |
| 6 | MVP hardening | NEXT | Full security rules, empty/error/offline states, validation. |
| 7 | Live vibe check | Planned (Should) | 50 m geofence, 1 check per user per spot per 15 min, expires after 45 min. |
| 8 | Secret hideouts | Planned (Should) | Invite token 16+ chars, members list, rules enforce access. |
| 9 | Barkada sessions, night theme | Could-have | Cut if behind. |
| 10 | Moderation and polish | Planned | Report button, onboarding, performance, feature freeze. |
| 11 | Testing and UAT | Planned | Test cases, 15-20 users, SUS survey. |
| 12 | Docs, APK, defense | Planned | Signed APK, demo script. |

*Sprint 3 is being built before Sprint 2 on purpose: the lab exam needs a working CRUD and does not need the map.

**Scope-cut order if behind:** fare estimator, barkada session pins, night-owl theme, extra metrics, menu photo gallery, passcode system. The fare estimator, following/profiles, and push notifications are future work and must NOT be built.


## 7. Spots CRUD (lab exam)

This is for a school laboratory exam. Requirement: implement ONE core feature with complete CRUD using Flutter and Cloud Firestore, with input validation, error handling, and proper code organization. The feature chosen is **Spots**.

| CRUD | What to build |
|---|---|
| Create | Add-spot form: name, category (dropdown), description, address/landmark, hours, price range. Sets ownerId, createdAt, updatedAt, status='active', visibility='public'. |
| Read | Spots list screen using a live Firestore stream, plus a spot detail view. Loading, empty, and error states. |
| Update | Edit form (same form screen as create). Owner only. Also supports Archive (status='archived') and Restore, matching the Figma. |
| Delete | 'Delete forever' with a confirmation dialog, owner only. Matches the Figma. |

**For this task, SKIP:** the map, the 'Pin your spot' step, photos, tags/filters, reviews, vibe check, secret hideouts. Keep lat and lng in the model as nullable fields so the map can fill them in later without changing the model.

**Validation rules:**

- Name: required, 3 to 50 characters.
- Category: required, chosen from a dropdown (not free text).
- Description: optional, max 300 characters.
- Hours: required.
- Address/landmark: optional, max 100 characters.
- Trim whitespace. Show inline field errors and a SnackBar on success or failure.

**UI rules:** only the owner (ownerId == FirebaseAuth.currentUser.uid) sees Edit, Archive, and Delete buttons. Everyone signed in can read public active spots. Archived spots appear only in the owner's Profile > Archived spots tab.


## 8. Folder structure (feature-first)

```
lib/
  core/
    theme/            app_colors.dart, app_theme.dart
    widgets/          shared widgets (loading, empty, error states)
  features/
    auth/             DONE - do not modify
    spots/
      data/           spot_repository.dart     (all Firestore calls)
      domain/         spot.dart                (model, toMap, fromDoc)
      presentation/   spots_list_screen.dart
                      spot_form_screen.dart    (create + edit)
                      spot_detail_screen.dart
                      widgets/
      providers/      spot_providers.dart      (Riverpod)
    map/              (Sprint 2)
    reviews/          (Sprint 5)
    vibe/             (Sprint 7)
    hideouts/         (Sprint 8)
```


## 9. Firestore data model

| Collection | Key fields |
|---|---|
| users | uid, displayName, photoUrl, createdAt |
| spots | id, name, category, description, address, hours, priceRange, tags[], lat?, lng?, ownerId, visibility ('public' or 'secret'), status ('active' or 'archived'), photoUrls[], createdAt, updatedAt |
| spots/{id}/reviews/{userId} | userId, userName, rating (1-5), comment (max 300), photoUrl?, createdAt, updatedAt; one review per user |
| spots/{id}/vibeChecks | userId, status (chill, moderate, packed), createdAt |
| spots/{id}/members | userId, joinedAt (secret spots) |
| invites/{token} | spotId, createdBy, expiresAt |
| sessions | spotId, hostId, title, startsAt, expiresAt |
| reports | targetType, targetId, reporterId, reason, status |

For the lab, only users and spots are used. Use serverTimestamp for createdAt and updatedAt. Model classes need fromDoc(DocumentSnapshot) and toMap(). Handle missing or null fields defensively (missing visibility = public, missing status = active).

The spot detail screen derives its live average rating and count from the reviews subcollection.


## 10. Firestore security rules (starting point)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == uid;
    }
    match /spots/{spotId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null
        && request.resource.data.ownerId == request.auth.uid
        && request.resource.data.name is string
        && request.resource.data.name.size() >= 3
        && request.resource.data.name.size() <= 50;
      allow update, delete: if request.auth != null
        && resource.data.ownerId == request.auth.uid;
    }
  }
}
```

Later sprints will tighten this: secret spots readable only by owner and members, invite tokens readable with get but not list, rating 1 to 5, vibe check rate limits.


## 11. Coding conventions

- Null safety everywhere. Small widgets. No business logic or Firestore calls inside build methods.
- UI talks to providers, providers talk to the repository, only the repository touches Firestore.
- Use StreamProvider for live lists and AsyncNotifier or simple providers for actions. Use AsyncValue.when for loading/data/error.
- Use const constructors where possible. Name files in snake_case, classes in PascalCase.
- Short comments only where the reason is not obvious. The developer must be able to explain every file in an oral defense, so keep the code readable and not clever.
- Pin package versions in pubspec.yaml once a build works, and tell me the versions used.


## 12. Known limitations (for context, do not try to fix)

- GPS can be spoofed and is weak indoors, so vibe check uses a geofence, rate limit, expiry, and aggregation.
- OSM public tile servers are for development and demo scale only.
- No push notifications, no following, no fare estimator in this version.


## Run locally
1. Install Flutter and set up an Android device or emulator
2. `flutter pub get`
3. For photo uploads, create a Cloudinary unsigned image upload preset restricted to JPEG/PNG, then run with your cloud name and preset: `flutter run --dart-define=CLOUDINARY_CLOUD_NAME=your-cloud-name --dart-define=CLOUDINARY_UPLOAD_PRESET=your-unsigned-preset`
4. `firebase deploy --only firestore:rules` to publish the review access rules before testing reviews against Firebase.
5. `flutter run`
