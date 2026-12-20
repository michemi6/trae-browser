# Trae Browser

An Android web browser built with Flutter. It embeds a real Android `WebView`
(via `flutter_inappwebview`) and ships the v1 feature set: tabs, an address bar,
back/forward/reload, bookmarks, history, downloads and an incognito mode.

> This project is **Android only**. The `android/` platform folder is *not*
> committed — it is generated on demand by [`tools/scaffold_android.sh`](tools/scaffold_android.sh)
> and then patched with the native settings a browser needs. This keeps binary
> Gradle wrapper files and launcher icons out of git and guarantees the platform
> folder always matches the installed Flutter version.

## Features

- **Tabbed browsing** — open, switch and close multiple tabs; incognito tabs are
  isolated per tab.
- **Address bar** — type a URL or a search query; choose from Google, Bing,
  DuckDuckGo or Baidu.
- **Navigation** — back, forward, reload/stop, and Android back-button handling.
- **Bookmarks & history** — persisted with `shared_preferences`.
- **Downloads** — streamed to the app's documents folder, with progress and a
  system "open file" action.
- **Incognito mode** — skips history recording and does not persist state.

## Requirements

- Flutter **stable** (Dart 3.4+)
- JDK **17**
- Android SDK (compileSdk/NDK as pulled by the Flutter Gradle plugin)

## Build locally

```bash
# 1. Generate the Android platform + apply the native overlay.
bash tools/scaffold_android.sh

# 2. Fetch packages.
flutter pub get

# 3. Patch the InAppWebView Gradle file for Android Gradle Plugin 8.7+.
bash tools/patch_inappwebview.sh

# 4. Build.
flutter build apk --release
```

The APK is written to
`build/app/outputs/flutter-apk/app-release.apk`. Install it with:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

To run in debug (with web-view remote debugging via `chrome://inspect`):

```bash
flutter run
```

## Build on GitHub (no local SDK needed)

[`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) builds the
release APK on every push to `main`/`master` and on manual dispatch:

1. It sets up JDK 17 + the latest stable Flutter.
2. Runs `tools/scaffold_android.sh` to create and patch `android/`.
3. Runs `flutter build apk --release`.
4. Uploads the result as the **`trae-browser-apk`** artifact.

Download the APK from the run's **Artifacts** section in the GitHub *Actions*
tab.

## Publish this repository to GitHub

From the project root:

```bash
git init
git add .
git commit -m "Initial commit: Android browser with GitHub Actions APK build"

# Create an empty repository on GitHub first (no README/.gitignore), then:
git branch -M main
git remote add origin https://github.com/<your-user>/<your-repo>.git
git push -u origin main
```

As soon as you push, the workflow runs and the APK artifact becomes available.

## Android specifics

The overlay adds, on top of Flutter's generated project:

- `INTERNET` / `ACCESS_NETWORK_STATE` permissions.
- Android 11+ `<queries>` so `tel:`, `mailto:`, `http(s):` and "open file"
  intents can resolve to external apps.
- `android:usesCleartextTraffic="true"` plus a `network_security_config.xml`
  that also trusts user-installed CA certificates (typical for a browser).
- An app label of **Trae Browser**.

Downloaded files are opened through the `FileProvider` that `open_filex`
registers automatically.

## Project layout

```
lib/
  main.dart                 # app entry point + theming
  models/                   # bookmark, history entry, download item, tab
  screens/                  # browser, bookmarks, history, downloads, settings
  services/                 # storage + download services
  state/browser_manager.dart# ChangeNotifier holding all app state
  utils/                    # small helpers
  widgets/                  # browser view, url bar, tab strip, ...
tools/
  scaffold_android.sh       # generate + patch the android/ folder
  android_overlay/          # native files copied over the generated project
.github/workflows/
  build-apk.yml             # CI that produces the release APK
```
