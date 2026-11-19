# TuneTag - Material 3 MP3 Tag Editor

A modern Material 3 MP3 Tag Editor Android application built with Flutter, designed with the **Tonal Indigo Expressive** design system.

---

## Features (v1.0.0)

- **Material 3 Design:** Pixel-perfect implementation of the dark tonal indigo palette (`#131318`, `#C4C0FF`, `#483FB0`, `#FAB97B`).
- **Single Track Tagging:** Edit Title, Artist, Album, Release Year, Genre, Track Number, and Cover Art.
- **Apple iTunes Metadata Search:** Free, 1-click official metadata and high-res cover art lookup.
- **Multi-Provider Lyrics Support:** 
  - **LRCLIB:** Synchronized (`.lrc`) and plain text lyrics with fuzzy fallback.
  - **SimpMusic API:** Fast, community-driven synced & plain lyrics engine.
  - Interactive manual search dialog with real-time preview and one-click import.
- **Music Library Browser:** Instant search, sorting, tag health filters (*Missing Tags*, *Organized*), and built-in audio preview player.
- **File Renaming Templates:** Custom pattern tokens (`%artist% - %title%`, `%track% - %title%`, etc.).
- **Google Play Storage Policy Compliant:** Uses Scoped Media permissions (`READ_MEDIA_AUDIO` on Android 13+, standard storage on Android 12-) without restricted permissions.

---

## 📁 Project Structure

```
TuneTag/
├── android/                   # Native Android configuration (Kotlin, Gradle)
├── assets/                    # Bundled assets (app icons, demo files)
├── docs/                      # Planning, UI specifications, and mockups
│   ├── design_mockups/        # Stitch Material 3 mockups
│   └── ui_ux_plan.md          # Architecture and design doc
├── lib/                       # Flutter / Dart source code
│   ├── main.dart              # App entry point
│   ├── models/                # Track data models
│   ├── screens/               # Application UI screens
│   ├── services/              # iTunes, LRCLIB, SimpMusic & Tagger services
│   └── theme/                 # AppTheme & color schemes
├── scripts/                   # Developer utilities
│   └── create_sample_music.py # Test audio file generator
├── store_assets/              # Play Store listing graphics & screenshots
│   ├── screenshots/           # Device preview screenshots
│   ├── playstore_icon_512x512.png
│   ├── playstore_feature_graphic_1024x500.png
│   └── TuneTag_loading_animation.gif
├── test/                      # Unit and integration test suites
└── pubspec.yaml               # Flutter package configuration
```

---

## 🚀 How to Run & Build

### 1. Run on Device / Emulator
```bash
flutter pub get
flutter run
```

### 2. Run Tests
```bash
flutter test test/unit_test.dart
```

### 3. Build Google Play Release App Bundle (.aab)
```bash
flutter build appbundle --release
```
The release bundle is generated at:
`build/app/outputs/bundle/release/app-release.aab`
