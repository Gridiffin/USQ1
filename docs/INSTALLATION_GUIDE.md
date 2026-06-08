# Installation Guide — UNIMAS Side Quest (Developer / Admin)

## Supported Platforms

- Android (primary)
- iOS
- Web
- macOS
- Windows
- Linux: present in the repo, but note `lib/firebase_options.dart` throws an UnsupportedError for Linux — Firebase options may not be configured for Linux. (TODO: confirm)

## Prerequisites

- Flutter SDK (project `environment` in `pubspec.yaml` specifies `sdk: ^3.6.0`).
- Dart SDK (installed with Flutter).
- Android SDK and Android Studio (for Android builds).
- Xcode (for iOS builds and signing).
- For Windows/macOS desktop builds: Visual Studio (Windows) / Xcode (macOS) per Flutter desktop requirements.
- Node / Firebase CLI only if you intend to run or deploy Functions / Hosting (repo contains `firebase.json`).
- An active Firebase project. This repo includes pre-generated Firebase options in `lib/firebase_options.dart` (project id: `usq1-7119d`).
- Cloudinary account and **upload preset** — code uses a placeholder `upload_preset` in Cloudinary upload calls (TODO: replace with real preset).

## Repository Setup

1. Clone the repository:

```bash
git clone <REPO_URL>
cd USQ1
```

2. Install Dart/Flutter toolchain

Follow the official Flutter install docs for your OS: https://flutter.dev/docs/get-started/install

3. Fetch packages

```bash
flutter pub get
```

4. Verify Firebase configuration

- The project contains `lib/firebase_options.dart` and `firebase.json` with entries for Android/iOS/web/windows/macOS. If you need to reconfigure Firebase for a different project, run the FlutterFire CLI and regenerate `lib/firebase_options.dart`.
- Android: `android/app/google-services.json` is present in the repo. If you replace the Firebase project, update or replace this file.
- TODO: Confirm any Firebase service account keys or CI credentials required for your environment.

5. Cloudinary configuration

- The app uploads images to Cloudinary using code in `lib/src/screens/profile/uploadservice.dart` and `lib/src/screens/profile/settings.dart`.
- The code sets `request.fields['upload_preset'] = 'upload_preset'` — replace `'upload_preset'` with your Cloudinary upload preset in the source code or wire it to an env variable (repo `.gitignore` contains `.env`).
- TODO: If you prefer environment variables, add `.env` to the project root (not checked in). The repo lists `flutter_dotenv` in `pubspec.yaml`, but concrete `.env` usage is TODO.

## Build & Run (examples)

- Run on connected Android device or emulator:

```bash
flutter run --device-id <device-id>
# or simply
flutter run --no-enable-impeller
```

- Build Android APK (release):

```bash
flutter build apk --release
```

- Build iOS (requires macOS & code signing):

```bash
flutter build ios --release
# Then use Xcode to archive/sign and submit to App Store as needed
```

- Build Web:

```bash
flutter build web
# Serve with: firebase hosting or any static server
```

- Build Windows/macOS:

```bash
flutter build windows
flutter build macos
```

## Configuration Notes

- API keys and secrets found in `lib/firebase_options.dart` are already present for the project's Firebase instance `usq1-7119d`.
- Cloudinary: replace the `upload_preset` string with a real preset from your Cloudinary dashboard or use an environment variable.
- Local Android SDK path: `android/local.properties` should contain `sdk.dir` — Flutter or Android Studio will generate this automatically. Do not commit local machine SDK paths.

## Verification Steps

1. Start the app (see Build & Run). The app should show the splash screen and navigate to the Login screen.
2. Attempt to register or log in. Firebase initialization messages appear in the console. If Firebase fails to initialize, verify `lib/firebase_options.dart` and `google-services.json`.
3. Create a test listing with an image to confirm Cloudinary upload and that the created Firestore document contains `imageUrl`.
4. Open a listing and start a chat to confirm messages are written to `chats/{chatId}/messages` in Firestore.

## Uninstall / Cleanup

- Clean build artifacts:

```bash
flutter clean
rm -rf build/ .dart_tool/ # optional: remove other caches
```

- Remove local Firebase/credential files (if any) and `local.properties` if you plan to move the project.

## Troubleshooting (for maintainers)

- Firebase initialization errors: ensure `DefaultFirebaseOptions.currentPlatform` has valid values and that the Firebase project is enabled for the target platform.
- Cloudinary uploads return non-200: check the `upload_preset` value and Cloudinary account settings (unsigned upload presets must be enabled for direct client uploads).
- Missing Google services file for Android/iOS: obtain `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) from your Firebase console and place them in the platform folders.

## TODO / Unknowns (from repo scan)

- Confirm whether a `.env` file pattern is required and which keys should be present.
- Confirm admin / maintainer contact details for support.
- Confirm whether CI/CD (Fastlane / GitHub Actions / Firebase Hosting) is required — repo does not include CI config.

---
*This guide was created from the repository sources. Any environment-specific secrets or deployment instructions that are not present in the code have been marked TODO.*
