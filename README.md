# macOS XLIFF Translation Editor

A lightweight, high-performance, native macOS application built with SwiftUI to view, search, filter, and edit XLIFF 1.2 translation files.

![XLIFF Editor](https://images.unsplash.com/photo-1546410531-bb4caa6b424d?auto=format&fit=crop&w=800&q=80) *(Sample image)*

## Features

- **Split View Navigation**: Elegant three-pane layout featuring:
  - **Sidebar**: Document stats (Total, Untranslated, Translated, Needs Review) and filter categories.
  - **List Table**: Clean list of translation strings displaying IDs, Source, Target, and current Status.
  - **Detail Pane**: Comprehensive detail editor offering read-only source text (with one-click copy), an editable translation area, a translation status picker (segmented control), and context/developer notes.
- **Search & Filters**: Instantly find translation units using case-insensitive search matching IDs, source, target, or translator notes. Filter segments based on translation status.
- **XML Structure Protection**: Built on macOS Foundation's native `XMLDocument` XPath system. When saving, the app preserves all original XML namespaces, custom tags, and formatting (round-tripping), preventing metadata corruption.
- **Native Keyboard Shortcuts**:
  - `⌘ O` to Open an XLIFF file
  - `⌘ S` to Save changes
  - `⇧ ⌘ S` to Save As...

---

## Getting Started

### 1. Build and Bundle the Application
To build the application and package it into a native, double-clickable macOS app bundle (`XLIFFEditor.app`), run the provided build script in your terminal:
```bash
./build_app.sh
```

### 2. Run the App
Once compiled, you can launch the app directly:
```bash
open XLIFFEditor.app
```
Alternatively, double-click the `XLIFFEditor.app` icon in Finder.

### 3. Test with the Sample File
A test translation file named `sample.xliff` has been created in the project directory. Open the app, press `⌘O`, and select `sample.xliff` to try out the interface!

---

## Project Structure

- `Package.swift` — Swift Package Manager configuration.
- `build_app.sh` — Bash script to compile the release binary and structure the `.app` bundle.
- `sample.xliff` — A pre-configured XLIFF 1.2 sample file for testing.
- `Sources/xliff-editor/`
  - `xliff_editor.swift` — App entry point and window configuration.
  - `Models/`
    - `TranslationUnit.swift` — Model representing a single `<trans-unit>`.
    - `XLIFFDocument.swift` — Core parser using macOS native `XMLDocument`.
  - `ViewModels/`
    - `XLIFFEditorViewModel.swift` — MVVM state coordinator, filtering, and saving logic.
  - `Views/`
    - `AppView.swift` — Main layout containing split navigation & toolbar actions.
    - `SidebarView.swift` — Interactive metrics sidebar.
    - `ListView.swift` — Searchable table view of segments.
    - `DetailView.swift` — Detailed editing panel.
