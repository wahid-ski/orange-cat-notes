# 🍊 Orange Cat Notes

A cozy Flutter Android love-note app with an **animated** native Android home-screen widget that two phones share in real time via **Supabase Realtime**.

## Features
- Warm cream (`#FFF6EC`) & soft tangerine (`#FF8C42`) Material 3 theme
- Animated pixel-art orange tabby cat with a tiny pixel orange fruit across 5 moods: `love`, `miss`, `hug`, `orange`, and `sleep`
- **Animated native Android home-screen widget** (`ViewFlipper` with 3 crisp nearest-neighbor pixel-art frames per mood)
- **Real-time Supabase sync** on `public.couples` (`code`, `note`, `sender`, `mood`, `updated_at`) — no login needed!
- Background widget auto-refresh + **tap-to-refresh (`↻`)** button right on the home screen widget
- **One-tap WhatsApp invite sharing** for your secret couple code
- Smooth in-app note & mood transition animations + relative timestamps (`just now`, `5m ago`, etc.)

## How to Use Together
1. Install the APK on both Android phones (allow "Install unknown apps" if prompted).
2. Enter your nickname and generate/type a **secret couple code** (e.g. `ORANGE-420`).
3. Tap **Share code (WhatsApp)** to send the code to your partner.
4. On both phones, long-press the home screen → **Widgets** → **Orange Cat Notes** (or tap **Add widget** inside the app).

## Development
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
The Supabase URL and **publishable** key live in `lib/config/supabase_config.dart` and can be overridden with `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
