# Yaksha

Family + business records app (Flutter + Go + Postgres). Spec: [docs/SPEC.md](docs/SPEC.md). Changes: [docs/CHANGELOG.md](docs/CHANGELOG.md). One-time account setup: [docs/SETUP.md](docs/SETUP.md).

| Folder | What |
|---|---|
| `app/` | Flutter app (Android + iOS). See [app/README.md](app/README.md) |
| `backend/` | Go API (Fiber v3) + migrations |
| `infra/` | Docker Compose for local dev; later Cloud Run deployment |
| `.github/workflows/` | CI: backend tests + Docker image, app tests + dev APK |

## Run locally

Requirements: Flutter 3.47, Go 1.27, Docker Desktop, Android Studio (Android SDK + emulator).

```sh
# Backend: Postgres + migrations + API on http://localhost:8080
docker compose -f infra/docker-compose.yml up --build

# Backend tests (the migration test runs only when TEST_DATABASE_URL is set)
cd backend && go test ./...

# App (Android emulator, dev flavor)
cd app
flutter run --flavor dev \
  --dart-define-from-file=brand/yaksha/brand.json \
  --dart-define-from-file=config/env.dev.json \
  --dart-define-from-file=config/firebase.dev.json
```

`app/config/firebase.dev.json` is git-ignored; create it with `app/tool/firebase_config.dart` (see app README).
Sign in on the emulator with the Firebase test number from the Firebase console (no SMS is sent).

## Rules
See [CLAUDE.md](CLAUDE.md): no secrets in git, no hard deletes, audit every write, scope every query by tenant and access.
