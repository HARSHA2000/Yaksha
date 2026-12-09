# Yaksha app (Flutter)

## Configuration
All build-time config is passed with `--dart-define-from-file` (several files allowed):

| File | Committed | Contents |
|---|---|---|
| `brand/<brand>/brand.json` | yes | White-label: app name, application ID, colour, support email. Gradle reads the same file (`-Pbrand=<id>`, default `yaksha`) |
| `config/env.<env>.json` | yes | `APP_ENV`, `API_BASE_URL` |
| `config/firebase.<env>.json` | **no** | Firebase app IDs/keys, generated as below |

Flavors: `dev` (application ID `in.askyaksha.app.dev`, name "Yaksha Dev", allows http to a local API) and `prod` (`in.askyaksha.app`). iOS flavors are not set up yet (needs a Mac); iOS builds currently use `in.askyaksha.app`.

### Firebase config
After registering the app in Firebase, download `google-services.json` (Android) / `GoogleService-Info.plist` (iOS) **outside the repo**, then:

```sh
dart run tool/firebase_config.dart --env dev --android ~/Downloads/google-services.json
```

This writes `config/firebase.dev.json`. Without it the app builds and shows "Sign-in isn't set up for this build yet."

### API URL
`config/env.dev.json` points to `http://10.0.2.2:8080` (the host machine, from the Android emulator). On a real phone on the same Wi-Fi, override it:
`--dart-define=API_BASE_URL=http://<your-PC-LAN-IP>:8080`.

## Languages
Every UI string lives in `lib/src/l10n/app_en.arb`; no hard-coded text. After editing ARB files run `flutter gen-l10n` (also runs on `flutter pub get`). Kannada (`app_kn.arb`) comes in Phase 2.

## Release signing
`android/key.properties` + the keystore are git-ignored. CI writes them from GitHub Secrets (see `docs/SETUP.md`). Without them, release builds use the debug key.

## Tests
`flutter analyze && flutter test`
