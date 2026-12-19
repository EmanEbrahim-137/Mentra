# Mentra architecture

Mentra is a Flutter app. Code under `lib/` is grouped by feature, with shared UI, services, and models kept in their own folders.

## Layout

```
lib/
├── core/
│   ├── constants/     app_colors, app_strings, app_routes
│   ├── theme/         app_theme
│   └── utils/         formatters, validators
├── data/
│   └── models/        user, role, request, equipment, permission (+ index.dart)
├── features/
│   ├── auth/          screens and auth services
│   ├── employee/      employee home and request details
│   ├── manager/       manager shell, tabs, review, manager widgets
│   ├── technician/    technician home, tasks, in-progress, notifications
│   ├── requests/      request service
│   └── shared/        workspace router, notifications, chatbot, my requests
├── shared/
│   ├── services/      Firebase, notifications, equipment, users, chatbot
│   └── widgets/       common, cards, forms, navigation, feedback, branding, background
├── firebase_options.dart
└── main.dart
```

`index.dart` files re-export the public files in that folder.

## How a session starts

`main.dart` initializes Firebase and notifications, then shows `SplashScreen`. After onboarding and sign-in, `WorkspaceRouter` picks a home shell from the signed-in role id (`AppRoutes`): employee, technician, or facility manager.

Screens are opened with `MaterialPageRoute`. There is no named-route table.

## Where logic lives

- **Auth** (`features/auth/services/auth_manager.dart`) owns sign-in, sign-up, the current user, and permissions.
- **Requests** (`features/requests/services/request_service.dart`) reads and updates maintenance requests in Firestore and triggers notifications.
- **Equipment, users, notifications, and the chatbot** stay in `shared/services` because more than one role uses them.
- **Models** in `data/models` are the Firestore and UI shapes (including icons and status labels). They are not split into a separate domain layer, because the same types are what the screens render.
- **Firestore access** stays inside the services. There is no extra repository wrapper in front of them.

## Imports

Prefer `package:maintera/...` when importing another folder. Same-folder files can use a relative import.

Feature screens should not import `lib/screens` or `lib/models`. Those folders were removed after the move.
