# TuneTag — Batch Tagging Architecture & Implementation Document

> **Goal:** Enable safe, fast, and **100% Google Play Store policy compliant** batch audio tagging in TuneTag across Android 10–16 without requiring `MANAGE_EXTERNAL_STORAGE`.

---

## 1. Executive Summary & Feasibility

**Status:** Fully feasible using TuneTag's existing architecture.

TuneTag already has the core building blocks:
* **Multi-select UI & Grouped Views:** `LibraryScreen` (`_isSelectMode`, `_selectedIds`, and `_showGroupedTracksModal` for Albums, Artists, and Folders).
* **Hybrid Storage Access:** Persistent SAF (`ACTION_OPEN_DOCUMENT_TREE`) primary path + `MediaStore.createWriteRequest()` fallback in `android/app/src/main/kotlin/com/tunetag/mp3tageditor/MainActivity.kt`.
* **Tag Engine:** `TaggerService.writeTags()` backed by `audiotags` (Rust `lofty`) + `MediaScannerConnection`.
* **Metadata & Lyrics Engines:** `MetadataSearchService` (iTunes + Deezer + JioSaavn with caching & ranking) and `LrclibService` / `SimpMusicService`.

To scale from single-track edits to **10–200+ tracks at once**, four engineering constraints must be handled explicitly:
1. **Single-prompt Android 11+ batch writes** (`batchOverwriteMediaFiles`).
2. **API rate-limit throttling** for online batch lookups.
3. **Memory & temp-file bounds** (`coverBytes` and `cacheDir`).
4. **Progress, cancellation, and diff-review UX** so users never corrupt files or blindly overwrite good tags.

---

## 2. System Architecture & Write Pipeline

```mermaid
flowchart TD
    UI[LibraryScreen / Album Sheet\nSelect N Tracks] --> Mode{Batch Mode}
    Mode -->|Mode 1| Manual[Manual Batch Tag Editor\nShared Artist/Album/Year/Genre/Cover]
    Mode -->|Mode 2| Filename[Filename -> Tags Parser\nOffline Regex / Template]
    Mode -->|Mode 3| AlbumMatch[Album-Level Online Match\n1 Album Query -> N Tracks]
    Mode -->|Mode 4| AutoQueue[Per-Track Auto-Fill Queue\nThrottled MetadataSearchService]

    Manual --> Preview[Diff Preview & Confirmation]
    Filename --> Preview
    AlbumMatch --> Preview
    AutoQueue --> Preview

    Preview --> Stage[Stage Tags via AudioTags.write\nin App Cache sequentially]
    Stage --> CheckSAF{File inside\nPersisted SAF Tree?}
    CheckSAF -->|Yes| SAFWrite[Write via SAF Document URI\nZero Popups]
    CheckSAF -->|No| MediaBatch[Batch MediaStore.createWriteRequest\n1 Prompt for All Remaining URIs]
    MediaBatch --> CopyBack[Stream Cache -> ContentResolver URI\n& Delete Temp Files]
    SAFWrite --> Scan[MediaScanner + Invalidate Track Cache]
    CopyBack --> Scan
```

---

## 3. Core Technical Bottlenecks & Solutions

### 3.1 Android 11+ Scoped Storage (`batchOverwriteMediaFiles`)
Currently, `MainActivity.kt` has `batchRenameMediaFiles` (which groups all non-SAF files into **one** `MediaStore.createWriteRequest()` prompt), but `overwriteMediaFile` only accepts **one file at a time**.
* **Problem:** If a user edits 30 songs inside `Download/` (or hasn't granted SAF folder access) and TuneTag calls `TaggerService.writeTags()` 30 times, Android will pop up **30 consecutive permission dialogs**.
* **Solution:** Add `batchOverwriteMediaFiles(items: List<{id, targetPath, sourcePath}>)` to `MainActivity.kt`:
  1. For each track, `TaggerService` attempts direct `AudioTags.write(track.filePath, tag)` (fast path for app-owned files or Android $\le 10$).
  2. Any blocked tracks are tagged into temporary `cacheDir` files (`sourcePath`).
  3. Native Kotlin checks `findSafDocumentUri(targetPath)` first:
     * **SAF-covered tracks:** Overwritten silently with zero prompts.
     * **Remaining tracks:** Collected into `urisNeedingAuth`, authorized with **one single** `MediaStore.createWriteRequest(contentResolver, urisNeedingAuth)`, then copied via `ContentResolver.openFileDescriptor(uri, "rw")`.
  4. All temporary `cacheDir` files are deleted inside a `finally` block.

### 3.2 Online API Rate Limiting & Cost Control
Public endpoints enforce strict burst limits:
* **iTunes Search API:** ~20 requests/minute per IP (bursts trigger `403` / `429`).
* **Deezer API:** 50 requests per 5 seconds per IP.
* **JioSaavn / LRCLIB / SimpMusic:** Community/public endpoints throttle concurrent scraping.

**Batch Safeguards:**
* **Throttled Queue:** Process online lookups with `concurrency = 1` (or max `2`) and a `400–600 ms` delay between requests.
* **Album Cover Deduplication:** When multiple tracks resolve to the same `artworkUrl`, download the image bytes **once** and reuse the cached `Uint8List` across those tracks.
* **Lazy Deezer Album Lookup:** Cache `/album/{id}` by `albumId` in `DeezerService` so 12 tracks from the same album only trigger **1** album-detail request.
* **Album-First Strategy (Mode 3):** When tagging an album folder, query the album *once* instead of searching every song individually.

### 3.3 Memory (`coverBytes`) & Storage I/O Performance
* `Track.coverBytes` holds raw `Uint8List` artwork in RAM, and `AudioTags.write` rewrites the full audio file on disk when embedding artwork or resizing ID3 headers.
* Writing 100 tracks ($\approx 500\text{ MB}$–$1\text{ GB}$ of audio) takes **15–45 seconds** on mobile flash storage.
* **Solution:**
  * Process file writes **sequentially** (1–2 at a time) rather than holding 100 temp copies in `cacheDir` simultaneously.
  * Display a modal progress dialog (`Updating track 14 of 50...`) with a **Cancel** button that stops cleanly between tracks (never interrupting an active file write mid-stream).
  * Call `track.invalidateCache()` and update `LibraryScreen` stats once after completion.

### 3.4 Google Play Store Policy Compliance
* **No `MANAGE_EXTERNAL_STORAGE`:** Already removed in `AndroidManifest.xml` (`tools:node="remove"`).
* **100% Sanctioned APIs:** Uses `READ_MEDIA_AUDIO` (Android 13+) / `READ_EXTERNAL_STORAGE` (Android $\le 12$), `ACTION_OPEN_DOCUMENT_TREE` persistent SAF, and `MediaStore.createWriteRequest(List<Uri>)`.

---

## 4. The 4 Batch Tagging Modes

### Mode 1: Manual Batch Tag Editor *(Recommended First Release)*
Matches the design outlined in `docs/ui_ux_plan.md`. Best for fixing **Album**, **Artist**, **Year**, **Genre**, **Disc #**, and **Cover Art** across selected tracks.

* **UI Features:**
  * Header: `"Editing N Tracks"`.
  * **Per-field enable checkboxes:** Each field has a toggle/checkbox so unchecked fields are **never touched** (e.g., update `Album` and `Cover` without overwriting each song's individual `Artist`).
  * **"Fill empty fields only" switch:** Only populates tags that are currently blank on each track.
  * **Auto-Number Tracks (`01, 02, 03...`):** Optional toggle with a reorderable preview list to assign sequential `trackNo` values.
  * **Shared Cover Art Picker:** Choose from `MetadataSearchService` (iTunes / Deezer / JioSaavn) or local gallery image (`FilePicker`), plus an option to remove existing covers.

### Mode 2: Offline Filename → Tags Extractor
Best for cleanly named downloads (`01 - Shironamhin - Abar Hashimukh [320kbps].mp3`) with zero internet usage.

* **Pattern Presets (Inverse of Rename Template):**
  * `%track% - %artist% - %title%`
  * `%artist% - %title%`
  * `%track%. %title%`
  * `%artist% - %album% - %track% - %title%`
* **Noise Cleanup Toggle:** Reuse `QuerySanitizer` rules (`_`, `320kbps`, `[Official Video]`).
* **Live Preview Table:** Shows parsed `Track #`, `Artist`, and `Title` for every file before writing.

### Mode 3: Album-Level Online Match
Best accuracy-to-cost ratio when all selected tracks belong to one album.

* **Flow:**
  1. User searches **once** for the album name (e.g., `Bondho Janala Shironamhin`).
  2. Fetches full album tracklist + release year + genre + 1000×1000 cover art in **1–2 API calls**.
  3. Auto-pairs local files to album tracks by `trackNo` or normalized title similarity.
  4. User adjusts any mismatched pairs in a simple mapping list and taps **Apply All**.

### Mode 4: Per-Track Online Auto-Fill Queue
Best for a mixed folder of unrelated untagged downloads.

* **Flow:**
  1. Throttled worker runs `QuerySanitizer.clean()` → `MetadataSearchService.search(..., source: 'Auto')` per track.
  2. Optional toggle: **Also fetch Lyrics** (`LrclibService` + `SimpMusicService`).
  3. **Mandatory Review Screen (Before → After):**
     * High-confidence matches (score above threshold) are pre-checked.
     * Low-confidence or unmatched tracks are unchecked for manual selection/skipping.
     * User taps **Apply Checked** to commit writes.

---

## 5. Pros & Cons Comparison

| Mode | Pros | Cons |
| :--- | :--- | :--- |
| **1. Manual Batch Editor** | • 100% offline & deterministic<br>• Zero API limits or wrong matches<br>• Fixes shared album/artist/cover in seconds | • Does not fill unique fields (`Title`, `Lyrics`) |
| **2. Filename → Tags** | • Instant & 100% offline<br>• Extracts unique `Title`, `Artist`, `Track #` | • Fails on generic names (`AUD-001.mp3`)<br>• No cover art or release year |
| **3. Album-Level Match** | • Only 1–2 API calls for an entire album<br>• Guarantees consistent cover, year, genre, track numbers | • Only applies when all selected songs are from the same album |
| **4. Online Auto-Fill Queue** | • Hands-free tagging for mixed Bangla/Hindi/English downloads<br>• Can also batch-fetch synced/plain lyrics | • Slower due to rate-limit pacing<br>• Risk of remix/cover mismatches if not reviewed<br>• Fails on vague filenames |

---

## 6. UI Integration Points

1. **Multi-Select Action Bar (`library_screen.dart`):**
   * Currently shows `Batch Rename`.
   * Expand to a clean row/menu: **`Edit Tags`** (Mode 1), **`Auto-Fill`** (Mode 2/4), and **`Rename`** (existing).
2. **Grouped Sheets (`_showGroupedTracksModal`):**
   * Inside **Albums**, **Artists**, and **Folders** bottom sheets, add an **`Edit All`** action button in the sheet header to launch batch tagging directly for that group without manually checking every track.

---

## 7. Implementation Roadmap & Verification

### Recommended Build Order
1. **Native & Service Foundation:**
   * Add `batchOverwriteMediaFiles` to `MainActivity.kt`.
   * Add `TaggerService.batchWriteTags(List<BatchTagUpdate>, {onProgress, isCancelled})` with shared artwork caching and temp-file cleanup.
2. **Phase 1 UI:**
   * Build `BatchTagEditorScreen` (Mode 1) and connect it to `LibraryScreen` multi-select + grouped sheets.
3. **Phase 2 & 3 Enhancements:**
   * Add `FilenameParserService` (Mode 2) + Album Match & Throttled Auto-Fill Queue (Modes 3 & 4) using the same `batchWriteTags` pipeline.

### Verification Plan
* **Automated Tests:**
  * Unit tests for `FilenameParserService` pattern extraction (`%track% - %artist% - %title%`, underscores, noise stripping).
  * Unit tests for `batchWriteTags` progress callbacks, cancellation safety, and shared cover caching.
  * `flutter analyze` and `flutter test` with zero warnings/failures.
* **Manual Android Device Verification:**
  * **SAF folder:** Batch-edit 10+ tracks in `/Music` → verify **0 permission popups**, tags/covers persist in external player (VLC/Musicolet), and `LibraryScreen` stats update immediately.
  * **Non-SAF folder (`Download/`):** Batch-edit 5+ tracks → verify **1 single** `MediaStore.createWriteRequest()` prompt authorizes and updates all tracks cleanly.
  * **Cancellation:** Cancel mid-batch and verify completed tracks remain intact and `cacheDir` contains no leftover temp files.
