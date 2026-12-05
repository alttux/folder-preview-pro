# Folder Preview Pro — Reverse-Engineered Mechanics

Source inspected: `/Users/alttux/Downloads/Folder Preview Pro.app` (Info.plist, Extension Info.plist, `Localizable.strings`, `PreviewViewController.nib`, `PreviewPopoverViewController.nib`, `IconViewItem.nib`, ARM64 disassembly via `xcrun objdump` and `nm`).

## 1. Bundle & Quick Look Extension Architecture
- **Main App**: Swift + SwiftUI + AppKit (`ContentView`, `HomeView`, `AppearanceView`, `BehaviorsView`, `IgnoreFoldersView`, `AboutView`).
- **Minimum macOS**: `12.0` (`Info.plist`: `LSMinimumSystemVersion`).
- **Category**: `public.app-category.utilities`.
- **Quick Look Extension** (`PlugIns/Folder Preview Pro Extension.appex`):
  - `NSExtensionPointIdentifier`: `com.apple.quicklook.preview`
  - `QLIsDataBasedPreview`: `false` (URL-based preview via `preparePreviewOfFile(at:completionHandler:)`)
  - `QLSupportsSearchableItems`: `false`
  - `QLSupportedContentTypes` (15 UTIs): `public.folder`, `public.volume`, `com.apple.package`, `com.apple.applications-folder`, `com.apple.library-folder`, `com.apple.iconset`, `com.apple.dt.assetcatalog`, `com.apple.automator-workflow`, `com.apple.xcode.dsym`, `com.apple.xcode.archive`, `com.apple.mail.mbox`, `com.apple.mail.imapmbox`, `com.apple.mail.ewsmbox`, `com.apple.servers-folder`, `com.apple.server-applications-folder`.
  - Principal class: `PreviewViewController` (`NSViewController`, `QLPreviewingController`).

## 2. Disassembled Constants & Formulas (ARM64 Extension Binary)

### Grid Item & Icon Sizing (`0x10004d8f8` → `0x1000698f8`)
`-[PreviewViewController collectionView:layout:sizeForItemAtIndexPath:]` (`0x10004d8f8`) delegates sizing at `0x10004da04` to `0x1000698f8`, which indexes `__TEXT,__const` lookup tables by `IconSize` (`0..5`) and `TextSize` (`0..5`):
- **Icon sizes** (`0x1000d5480`): `[40.0, 64.0, 96.0, 128.0, 156.0, 200.0]` pt
- **Tile base widths** (`0x1000d54b0`): `[110.0, 110.0, 120.0, 156.0, 184.0, 240.0]` pt
- **Tile width text-size adjustments** (`0x1000d5540`): `[-4.0, -4.0, 0.0, 4.0, 8.0, 12.0]` pt
- **Icon vertical padding** (`0x1000d5450`): `[8.0, 8.0, 12.0, 20.0, 24.0, 24.0]` pt
- **Label spacing** (`0x1000d5420`): `[2.0, 2.0, 4.0, 4.0, 6.0, 6.0]` pt
- **Title line height** (`0x1000d54e0`): `[12.0, 12.0, 13.0, 14.0, 15.0, 16.0]` pt
- **Info / 2-line label height** (`0x1000d5510`): `[28.0, 28.0, 30.0, 32.0, 36.0, 40.0]` pt
- **Formulas** (`0x10006997c..0x100069994`):
  - `width = tileBaseWidth[iconSize] + widthAdjustment[textSize]`
  - `height = titleHeight[textSize] + iconPadding[iconSize] + iconDim[iconSize] + labelSpacing[textSize] + infoHeight[textSize] + 2.0`

### Outline List Row Height (`0x100074c14` → `0x100075f94`)
`-[PreviewViewController outlineView:heightOfRowByItem:]` (`0x100074c14`) calls `0x100075f94`:
- **Large Row Height** (`w9 == 1` at `0x100075fb8..0x100075fc4`): **`36.0` pt** (`0x4042000000000000`).
- **Regular Row Height** (`0x100075fd4`, table at `0x1000d5688` indexed by `textSize` `0..5`): **`[20.0, 20.0, 20.0, 21.0, 22.0, 23.0]` pt**.

### Text Sizes (`0x1000d5658`)
- **Text sizes** (`0..5`, `0x1000d5658`): **`[11.0, 12.0, 13.0, 14.0, 15.0, 16.0]` pt**.

### Window Dimensions (`0x10003cd98`, `0x1000d4b20..0x1000d4b58`, NIBs)
- `PreviewViewController.nib` root width: **`745` pt** (default height `520` pt *estimated*).
- `PreviewPopoverViewController.nib`: **`480 × 328` pt**.
- Window size presets in `__TEXT,__const`: **`(800, 600)`** (`0x1000d3740`), **`(960, 660)`** (`0x1000d4b50`), **`(1120, 720)`** (`0x1000d4b40`), **`(1280, 760)`** (`0x1000d4b30`), **`(1440, 820)`** (`0x1000d4b20`).

## 3. Sorting, Filtering & Behaviors
- **View Styles** (`PreviewViewController+ViewStyle.swift`): `List`, `Icons`, `DualColumns`.
- **Sort Options**: `Name`, `DateModified`, `DateCreated`, `DateLastOpened`, `DateAdded`, `Size`, `Kind`, plus `Ascending` toggle.
- **List Table Columns** (`PreviewViewController.nib`): `Name`, `Date Modified`, `Date Created`, `Date Last Opened`, `Date Added`, `Size`, `Kind`, `Comments`, `Tags`, `Dimensions`.
- **Settings Keys** (binary strings): `iconSize`, `rowHeight`, `textSize`, `viewStyleSettings`, `sortOptionForIconsView`, `sortOptionForListView`, `showHiddenFiles`, `keepFoldersOnTop`, `expandAllRows`, `showPathBar`, `showToolbar`, `windowSize`, `windowSizePreset`.
- **Behaviors**:
  - `Show Hidden Files` (default `false`, *estimated*)
  - `Keep Folders on Top` (default `true`, *estimated*)
  - `Expand All Child Folders` (default `false`, *estimated*)
  - `Folder Depth` limit (default `3`, *estimated*)
  - `Double-click to open files` (default `true`, *estimated*)

## 4. File & Navigation Actions
Observed selectors on `PreviewViewController`:
- `openURL:`, `openDoubleClickedRow:`, `openWithApp:`, `showOpenWithMenu:`
- `getInfo:`, `getPathBarURLInfo:`
- `moveToTrash:`
- `showInFinder:`, `showPathBarURLInFinder:`
- `copy:`, `copyPath:`, `ignoreFolder:`
- `goBack`, `goForward`, `slideToChangeIconSize:` (`0x1000710fc`)
- `changeFolderDepth:` (`0x100051188`), `changeRowHeight:` (`0x100051264`), `changeTextSize:` (`0x100051340`)
