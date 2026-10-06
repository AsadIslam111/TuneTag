# TuneTag - Material 3 MP3 Tag Editor

A modern Material 3 MP3 Tag Editor Android application built with Flutter, designed with the **Tonal Indigo Expressive** design system.

---

## Features (v1.0.0)

- **Material 3 Design:** Pixel-perfect implementation of the dark tonal indigo palette (`#131318`, `#C4C0FF`, `#483FB0`, `#FAB97B`).
- **Single Track Tagging:** Edit Title, Artist, Album, Release Year, Genre, Track Number, and Cover Art.
- **Apple iTunes Metadata Search:** Free, 1-click official metadata and high-res cover art lookup.
- **LRCLIB Lyrics:** Embedded synchronized (`.lrc`) and plain text lyrics fetched via LRCLIB open database.
- **Music Library Browser:** Instant search, sorting, tag health filters (*Missing Tags*, *Organized*), and built-in audio preview player.
- **File Renaming Templates:** Custom pattern tokens (`%artist% - %title%`, `%track% - %title%`, etc.).
- **Android Storage Ready:** Support for Android 13+ granular media permissions and Scoped Storage.
- **Batch Tag Editing:** Multi-select audio tracks to edit shared album, artist, genre, release year, or cover art in bulk.
- **Batch File Renaming:** Automatically rename multiple files simultaneously using custom token templates.

---

## Project Structure

```
tunetag/
├── pubspec.yaml
├── android/
│   └── app/src/main/AndroidManifest.xml
└── lib/
    ├── main.dart                          # App entry point & startup router
    ├── theme/
    │   └── app_theme.dart                 # Material 3 Tonal Indigo tokens & dynamic theming
    ├── models/
    │   └── track.dart                     # Track data model & ID3 tags
    ├── services/
    │   ├── tagger_service.dart            # Tag reading/writing & template engine
    │   ├── itunes_service.dart            # Apple iTunes Search API client
    │   └── lrclib_service.dart            # LRCLIB synced/plain lyrics client
    └── screens/
        ├── permission_screen.dart         # Storage permission onboarding
        ├── library_screen.dart            # Music Library Browser with multi-select
        ├── single_tag_editor_screen.dart  # Single Tag Editor
        ├── batch_tag_editor_screen.dart   # Batch Tag Editor (V1.1)
        └── settings_screen.dart           # App Settings & Preferences
```

---

## How to Run & Build

### 1. Run on Android Device / Emulator
Connect your Android phone (with USB debugging enabled) or start an Android emulator, then run:

```bash
cd "e:\Academic\Projects\MP3 Tagger\mp3_tagger_flutter"
flutter run
```

### 2. Run on Desktop (Windows / Chrome)
```bash
flutter run -d windows
# or
flutter run -d chrome
```

### 3. Build Release APK for Android Phone / Play Store
```bash
flutter build apk --release
```
The output APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`
