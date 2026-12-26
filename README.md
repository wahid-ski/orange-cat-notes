# 🍊 Orange Cat Notes

A cozy Flutter Android love-note app with a native Android home-screen widget that two phones can share in real time via Cloud Firestore.

## Features
- Warm cream (`#FFF6EC`) & soft tangerine (`#FF8C42`) Material 3 theme
- Animated pixel-art orange tabby cat with a tiny pixel orange fruit across 5 moods: `love`, `miss`, `hug`, `orange`, and `sleep`
- Crisp nearest-neighbor upscaled PNG drawables for the native Android widget (`cat_love.png`, `cat_miss.png`, `cat_hug.png`, `cat_orange.png`, `cat_sleep.png`)
- **Shared Couple Code** pairing modal stored locally in `SharedPreferences` (nickname + secret code, no login needed)
- Real-time Firestore sync on `couples/{code}` (`note`, `sender`, `mood`, `updatedAt`)
- Native Android home-screen widget (`OrangeCatWidgetProvider.kt`) with rounded speech bubble, mood image, `"From <sender>"` caption, and tap-to-open

## Enabling Real-Time Sync Between Two Phones
1. Create a Firebase project with **Cloud Firestore** enabled.
2. Add an Android app with package name **`com.lovecat.app`**.
3. Download `google-services.json` and place it at `android/app/google-services.json`.
4. Rebuild with `flutter build apk --release`.

*(Gradle automatically applies the `com.google.gms.google-services` plugin once `android/app/google-services.json` is present.)*

## Install on Android
Download `orange-cat-notes-release.apk` from the **Releases** page, tap it to install (allow "Install unknown apps" if prompted), then long-press your home screen → **Widgets** → **Orange Cat Notes**.
