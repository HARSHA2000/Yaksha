# One-time setup (Harsha)

Things only the account owner can do. Tick them off as they're done. Never paste keys, passwords or downloaded Firebase files into the repo or into chat; put them in GitHub Secrets or the git-ignored files named below.

## Status
| # | Step | Needed for | Status |
|---|---|---|---|
| 1 | Firebase project `yaksha-dev` (Spark), Phone auth on, test number added | Sign-in in dev | Done 9 Dec 2026 |
| 2 | Install Docker Desktop (needs admin + WSL) | Local Postgres/API | Done 10 Dec 2026 (Docker 29.10, Compose v5.8); compose, migrations and `/ready` verified |
| 3 | Install Android Studio (SDK + an emulator) | Building/running the Android app | Done 9 Dec 2026 (+ cmdline-tools, NDK 28.2, licenses accepted) |
| 4 | Register the **Android dev app** in `yaksha-dev` | Sign-in on Android | Done 9 Dec 2026 (app + SHA-1/SHA-256) |
| 4b | Firebase → Authentication → Settings → **SMS region policy**: allow **India** | Any phone sign-in, test numbers included (else error 17006 `operation-not-allowed`) | Done 9 Dec 2026; sign-in tested end to end on the emulator |
| 5 | Create the Android **upload key** and add CI secrets | Signed APKs from CI | To do |
| 6 | Push the repo to GitHub, add secrets | CI builds | To do |
| 7 | Upgrade `yaksha-dev` to Blaze, create GCP `prod` project | Cloud Run/Cloud SQL deploy | Later (when we deploy) |
| 8 | Apple Developer account; register iOS app | iOS | Later |

## 2. Docker Desktop
Run in an **admin** PowerShell: `wsl --install` (restart), then `winget install Docker.DockerDesktop`, start Docker Desktop once.
Check: `docker compose -f infra/docker-compose.yml up --build`, then open http://localhost:8080/health.

## 3. Android Studio
`winget install Google.AndroidStudio`, open it once, let it install the SDK, then create an emulator (Device Manager → Pixel, a recent Android image).
Then run `flutter doctor --android-licenses` and accept.
Also needed (done on 9 Dec 2026): SDK **cmdline-tools** (`Sdk\cmdline-tools\latest`) and **NDK 28.2.13676358**. The new cmdline-tools replace `sdkmanager` with `android sdk install ndk/28.2.13676358` (package paths use `/`).

## 4. Register the Android dev app in Firebase
1. Debug key fingerprints of this PC's `%USERPROFILE%\.android\debug.keystore` (read 9 Dec 2026; not secret). Builds made without the upload key, locally or in CI before step 5, are signed with this key:
   - SHA-1: `E8:FB:07:A4:CF:74:2D:48:EE:88:D7:9D:27:9D:8D:A5:97:33:19:F1`
   - SHA-256: `0D:4F:8D:AC:C2:35:48:13:D5:6A:96:29:4D:A0:D8:8C:95:4E:67:69:05:04:07:8C:8C:36:71:CA:8A:7C:4C:61`

   (To re-read them: `keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android`.) CI's debug key is a different, throwaway one, so CI APKs need the upload key (step 5) to sign in.
2. Firebase console → `yaksha-dev` → Project settings → Add app → Android:
   - Package name: **`in.askyaksha.app.dev`**
   - Nickname: `Yaksha Dev (Android)`
   - Debug SHA-1: from step 1. Afterwards add the SHA-256 too (Project settings → your app → Add fingerprint).
3. Download `google-services.json` to your Downloads folder (not into the repo).
4. `cd app && dart run tool/firebase_config.dart --env dev --android %USERPROFILE%\Downloads\google-services.json`
5. Add the upload-key SHA-1/SHA-256 from step 5 as well, so CI-built APKs can sign in.

## 5. Android upload key
Keep this file and its passwords safe (password manager + an offline backup). Losing it means you can't update the app on Play without Google's key-reset process.
```
keytool -genkeypair -v -keystore yaksha-upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
```
(`keytool` ships with Android Studio: `"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.) Store the `.jks` **outside** the repo.

## 6. GitHub secrets and variables
Repo → Settings → Secrets and variables → Actions:

| Name | Type | Value |
|---|---|---|
| `FIREBASE_DEV_CONFIG_JSON` | Secret | Contents of `app/config/firebase.dev.json` |
| `ANDROID_KEYSTORE_BASE64` | Secret | `[Convert]::ToBase64String([IO.File]::ReadAllBytes("yaksha-upload.jks"))` (PowerShell) |
| `ANDROID_KEYSTORE_PASSWORD` | Secret | Keystore password |
| `ANDROID_KEY_ALIAS` | Secret | `upload` |
| `ANDROID_KEY_PASSWORD` | Secret | Key password |
| `DEV_API_BASE_URL` | Variable | Dev API URL once deployed to Cloud Run (until then leave unset) |

## 8. iOS (later)
Needs an Apple Developer account and a Mac (or CI on macOS). Bundle IDs: `in.askyaksha.app` (prod), `in.askyaksha.app.dev` (dev, once iOS flavors are set up).
