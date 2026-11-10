# QELVORI mobile

Flutter app for QELVORI (Android, iOS and web). It talks to the Spring Boot backend in `../backend`.

## Run it

1. Start the backend (see the main README): `docker compose up -d`, then `cd backend && ./mvnw spring-boot:run`.
2. Run the app:

```bash
cd mobile
flutter pub get
flutter run            # pick an emulator, a simulator, a phone or Chrome
```

The app finds the local backend on its own: the Android emulator uses `http://10.0.2.2:8080`, everything else
`http://localhost:8080`. To use another server:

```bash
flutter run --dart-define=API_BASE_URL=https://api.example.com
```

On a real phone, use your computer's local IP address, e.g. `--dart-define=API_BASE_URL=http://192.168.1.20:8080`.

## What is in it

- Sign in and register; tokens are kept in secure storage and refreshed automatically
- Notes list with pull to refresh, favorites and swipe to move a note to the trash (with undo)
- Markdown editor that saves while you type, with a preview tab

## Structure

```
lib/
├── core/        config, network (Dio + token refresh), storage, router, theme
├── features/
│   ├── auth/    data, domain, presentation
│   └── notes/   data, domain, presentation
└── shared/      small reusable widgets
```

State management: Riverpod. Navigation: go_router. HTTP: Dio.

## Checks

```bash
dart format --output none --set-exit-if-changed lib test
flutter analyze
flutter test
```

GitHub Actions runs the same checks on every pull request that touches `mobile/`.
