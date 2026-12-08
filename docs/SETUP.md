# WalkLoop — Local Setup Guide (macOS + Android)

## 1. Install Flutter via Homebrew

```bash
brew install --cask flutter
```

Verify installation and check Android Studio / SDK status:

```bash
flutter --version
flutter doctor
```

If `flutter doctor` asks to accept Android licenses:

```bash
flutter doctor --android-licenses
```

*(Optional, for later iOS/macOS builds: install Xcode from App Store and `brew install cocoapods`.)*

## 2. Generate Platform Folders (`android/`, `ios/`, `macos/`)

From inside `/Users/inzheneher/LAB/walkloop`, run **without** `--overwrite` so existing `pubspec.yaml` and `lib/` files are preserved:

```bash
cd /Users/inzheneher/LAB/walkloop
flutter create . --platforms=android,ios,macos --org com.inzheneher --project-name walkloop
flutter pub get
```

## 3. Verify Build & Tests

```bash
flutter analyze
flutter test
```

## 4. Android Permissions (after `flutter create`)

Ensure `android/app/src/main/AndroidManifest.xml` includes:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

## 5. OpenRouteService API Key (for Phase 2)

1. Sign up for a free key at https://openrouteservice.org/dev/#/signup (2,000 requests/day).
2. Run the app with:

```bash
flutter run --dart-define=ORS_API_KEY=your_key_here
```

Without `ORS_API_KEY`, the app falls back to `MockRoutingProvider` for offline UI testing.
