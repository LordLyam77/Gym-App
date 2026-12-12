# Overload

A progressive overload gym tracker. Made by Lyam & Claude.

Plan your split by weekday, log sets one by one with a rest timer, and get told
when it's time to add weight (or hold after a tough jump).

## iPhone (web app on Vercel)

Vercel builds this repo on every push using `build-web.sh`, which installs
Flutter 3.50.2 and runs `flutter build web`. Settings come from `vercel.json`.

Open the site in Safari, tap **Share → Add to Home Screen**, then launch it from
the Home Screen. It runs full screen and works offline.

## Android

```
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.
