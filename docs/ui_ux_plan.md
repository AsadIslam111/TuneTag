# MP3 Tagger App - UI/UX & Page Plan

To keep the app clean, professional, and focused on its core utility (tagging), the design should follow modern Android Material Design guidelines. The app will consist of 4 primary screens.

---

## 1. Home / Library Browser Page
**Purpose:** This is the first screen the user sees. It allows them to navigate their device storage to find the music they want to edit.

**Layout & Design Elements:**
*   **Top App Bar:** Title ("MP3 Tagger"), Search icon, and a Settings icon.
*   **Navigation Tabs (Top or Bottom):**
    *   `Tracks`: A flat alphabetical list of all MP3s.
    *   `Albums`: Grid view showing album covers.
    *   `Artists`: List of artists.
    *   `Folders`: A standard file explorer view (crucial for power users who organize manually).
*   **List Items:** Each row shows a tiny thumbnail of the current cover art, Song Title (bold), and Artist - Album (subtext).
*   **Interactions:**
    *   *Single Tap:* Opens the **Single Tag Editor Page**.
    *   *Long Press:* Enters selection mode (checkboxes appear) to select multiple songs for the **Batch Editor Page**.

---

## 2. Single Tag Editor Page
**Purpose:** The core workspace for editing a single MP3 file.

**Layout & Design Elements:**
*   **Top App Bar:** "Edit Track", with an "Undo" icon and a prominent "Save" checkmark.
*   **Cover Art Header:** A large square showing the current album cover. 
    *   Tapping the image opens a menu: *Pick from Gallery*, *Search Web (iTunes API)*, or *Delete Cover*.
*   **Form Fields (Scrollable):**
    *   *Title* (Text Input)
    *   *Artist* (Text Input)
    *   *Album* (Text Input)
    *   *Track Number* (Small number input)
    *   *Release Year* (Number input)
    *   *Genre* (Dropdown / Text Input)
*   **Lyrics Section (Collapsible/Optional):** 
    *   An accordion menu labeled "Lyrics". When expanded, it shows a large text box. 
    *   Includes a button: *Fetch Lyrics* (Calls LRCLIB) or the user can just paste text manually.
*   **Bottom Action Bar:**
    *   *Auto-Fill Data:* Searches iTunes API by Title/Artist to auto-fill the form fields.
    *   *Rename File:* A button that suggests renaming the actual `.mp3` file based on the current tags (e.g., changing `track01.mp3` to `Artist - Title.mp3`).

---

## 3. Batch Tag Editor Page
**Purpose:** When a user selects multiple songs (e.g., an entire album folder), this page allows them to change shared data all at once.

**Layout & Design Elements:**
*   **Header:** Shows "Editing X Tracks".
*   **Cover Art:** One central cover art block. Changing this applies the image to *all* selected MP3s.
*   **Form Fields:**
    *   *Artist*
    *   *Album*
    *   *Year*
    *   *Genre*
    *   *(Notice that "Title", "Track Number", and "Lyrics" are hidden here, because those must be unique for every single song).*
*   **Action Button:** A massive "Apply to All" button at the bottom.

---

## 4. Settings Page
**Purpose:** Customization and app behavior controls.

**Layout & Design Elements:**
*   **Theme Options:** Light Mode, Dark Mode, System Default.
*   **Renaming Template:** A text field where power users can define how the "Rename File" button behaves. 
    *   *Default:* `%artist% - %title%`
    *   *Options:* `%album%`, `%track%`, `%year%`.
*   **Storage Access:** A button to grant or revoke Android SD Card / Folder permissions.

---

## Navigation Flow Summary
1. Open App -> **Home Page**
2. Browse to folder -> Tap a song -> **Single Editor Page** -> Edit Tags -> Save -> Back to Home.
3. Long press multiple songs -> **Batch Editor Page** -> Change Album Art for all -> Save -> Back to Home.
