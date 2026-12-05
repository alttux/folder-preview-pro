# Folder Preview Pro — Reverse-Engineered Mechanics

Source inspected: `/Users/alttux/Downloads/Folder Preview Pro.app` (Info.plist, Extension Info.plist, `Localizable.strings`, `PreviewViewController.nib`, `PreviewPopoverViewController.nib`, `IconViewItem.nib`, `nm` symbols, `strings`).

## 1. Bundle & Quick Look Extension Architecture
- **Main App**: Swift + SwiftUI + AppKit (`ContentView`, `HomeView`, `AppearanceView`, `BehaviorsView`, `IgnoreFoldersView`, `AboutView`).
- **Minimum macOS**: `12.0` (`Info.plist`: `LSMinimumSystemVersion`).
- **Category**: `public.app-category.utilities`.
- **Quick Look Extension** (`PlugIns/*.appex`):
  - `NSExtensionPointIdentifier`: `com.apple.quicklook.preview`
  - `QLIsDataBasedPreview`: `false` (URL-based preview via `preparePreviewOfFile(at:completionHandler:)`)
  - `QLSupportsSearchableItems`: `false`
  - `QLSupportedContentTypes`: `public.folder`, `public.volume`, `com.apple.package`, `com.apple.applications-folder`, `com.apple.library-folder`, `com.apple.iconset`, `com.apple.dt.assetcatalog`, `com.apple.automator-workflow`, `com.apple.xcode.dsym`, `com.apple.xcode.archive`, `com.apple.mail.mbox`, `com.apple.mail.imapmbox`, `com.apple.mail.ewsmbox`, `com.apple.servers-folder`, `com.apple.server-applications-folder`.
  - Principal class: `PreviewViewController` (`NSViewController`, `QLPreviewingController`).

## 2. View Modes & Layout Constants
- **View Styles** (observed in `PreviewViewController+ViewStyle.swift` symbols and `Localizable.strings`):
  - `List` (`as List`) — `NSOutlineView` with expandable child folders and columns: `Name`, `Date Modified`, `Date Created`, `Date Last Opened`, `Date Added`, `Size`, `Kind`, `Comments`, `Tags`, `Dimensions`.
  - `Icons` (`as Icons`) — `NSCollectionView` grid (`IconCollectionView`, `IconViewItem`) with thumbnail previews and `iconSizeSlider`.
  - `DualColumns` (`as Dual Columns`) — `ColumnSplitView` with folder list/tree on the left and live file preview/inspector (`InspectorView`) on the right.
- **Window Dimensions**:
  - `PreviewViewController.nib` root width: `745` pt (observed `{745, 40}` toolbar, `{745, 98}` outline view). Default height: `520` pt (*estimated*).
  - `PreviewPopoverViewController.nib` size: `{480, 328}` pt (observed).
- **Sizes & Presets** (names observed in `Localizable.strings` and symbols; numeric values *estimated*):
  - `IconSize` slider range: `24` – `128` pt, presets: `Small` = `36`, `Regular` = `64`, `Large` = `96` (*estimated*).
  - `RowHeight` presets: `Small` = `20`, `Regular` = `26`, `Large` = `34` pt (*estimated*).
  - `TextSize` presets: `Small` = `11`, `Regular` = `13`, `Large` = `15` pt (*estimated*).

## 3. Sorting, Filtering & Behaviors
- **Sort Options** (observed in `PreviewViewController` strings/symbols):
  - `Name`, `DateModified`, `DateCreated`, `DateLastOpened`, `DateAdded`, `Size`, `Kind`, plus `Ascending` boolean.
- **Settings Keys** (observed in binary strings, shared via App Group `UserDefaults`):
  - `iconSize`, `rowHeight`, `textSize`, `viewStyleSettings`, `sortOptionForIconsView`, `sortOptionForListView`, `showHiddenFiles`, `keepFoldersOnTop`, `expandAllRows`, `showPathBar`, `showToolbar`, `windowSize`, `windowSizePreset`.
- **Behaviors**:
  - `Show Hidden Files` (default `false`, *estimated*)
  - `Keep Folders on Top` (default `true`, *estimated*)
  - `Expand All Child Folders` (default `false`, *estimated*)
  - `Folder Depth` limit (default `3`, *estimated*)
  - `Double-click to open files` (default `true`, *estimated*)
  - `Ignore Folders` list of folder names excluded from scanning.

## 4. File & Navigation Actions
Observed selectors on `PreviewViewController`:
- `openURL:` / `openDoubleClickedRow:` — open file with default app or navigate into subfolder.
- `openWithApp:` / `showOpenWithMenu:` — list and launch compatible apps (`NSWorkspace.urlsForApplications(toOpen:)`).
- `getInfo:` / `getPathBarURLInfo:` — open file properties / Get Info inspector or Finder Info.
- `moveToTrash:` — move selected items to Trash (`FileManager.trashItem`).
- `showInFinder:` / `showPathBarURLInFinder:` — reveal item in Finder (`NSWorkspace.activateFileViewerSelecting`).
- `copy:` / `copyPath:` — copy file URL or path to pasteboard.
- `ignoreFolder:` — add folder name to ignored list.
- `goBack` / `goForward` — navigate subfolder history stack.
- `togglePathBar:`, `toggleToolbar:`, `toggleHiddenFiles:`, `toggleKeepFoldersOnTop:`, `toggleExpandAllChildFolders:`.
