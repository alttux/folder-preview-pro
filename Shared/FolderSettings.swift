import Foundation
import SwiftUI

enum ViewStyle: String, CaseIterable, Codable, Identifiable {
    case list = "list"
    case icons = "icons"
    case dualColumns = "dualColumns"

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .list: return L10n.tr("view.list")
        case .icons: return L10n.tr("view.icons")
        case .dualColumns: return L10n.tr("view.dualColumns")
        }
    }

    var systemImage: String {
        switch self {
        case .list: return "list.bullet.indent"
        case .icons: return "square.grid.2x2"
        case .dualColumns: return "rectangle.split.2x1"
        }
    }
}

enum SortOption: String, CaseIterable, Codable, Identifiable {
    case name = "name"
    case dateModified = "dateModified"
    case dateCreated = "dateCreated"
    case dateLastOpened = "dateLastOpened"
    case dateAdded = "dateAdded"
    case size = "size"
    case kind = "kind"

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .name: return L10n.tr("sort.name")
        case .dateModified: return L10n.tr("sort.dateModified")
        case .dateCreated: return L10n.tr("sort.dateCreated")
        case .dateLastOpened: return L10n.tr("sort.dateLastOpened")
        case .dateAdded: return L10n.tr("sort.dateAdded")
        case .size: return L10n.tr("sort.size")
        case .kind: return L10n.tr("sort.kind")
        }
    }
}

enum SizePreset: String, CaseIterable, Codable, Identifiable {
    case small = "small"
    case regular = "regular"
    case large = "large"

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .small: return L10n.tr("size.small")
        case .regular: return L10n.tr("size.regular")
        case .large: return L10n.tr("size.large")
        }
    }

    var iconPoints: Double {
        switch self {
        case .small: return 40
        case .regular: return 64
        case .large: return 96
        }
    }

    var rowHeightPoints: CGFloat {
        switch self {
        case .small: return 20
        case .regular: return 23
        case .large: return 36
        }
    }

    var textSizePoints: CGFloat {
        switch self {
        case .small: return 11
        case .regular: return 13
        case .large: return 16
        }
    }

    var textSizeIndex: Int {
        switch self {
        case .small: return 0
        case .regular: return 2
        case .large: return 5
        }
    }
}

enum WindowSizePreset: String, CaseIterable, Codable, Identifiable {
    case systemDefault = "systemDefault"
    case compact = "compact"
    case standard = "standard"
    case large = "large"

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .systemDefault: return L10n.tr("window.systemDefault")
        case .compact: return L10n.tr("window.compact")
        case .standard: return L10n.tr("window.standard")
        case .large: return L10n.tr("window.large")
        }
    }

    var cgSize: CGSize {
        switch self {
        case .systemDefault: return CGSize(width: 745, height: 520)
        case .compact: return CGSize(width: 960, height: 660)
        case .standard: return CGSize(width: 1120, height: 720)
        case .large: return CGSize(width: 1280, height: 760)
        }
    }
}

enum L10n {
    private static var isRussian: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("ru") ?? false
    }

    static func tr(_ key: String) -> String {
        let ru: [String: String] = [
            "app.title": "Folder Preview",
            "app.subtitle": "Расширение «Быстрый просмотр» для папок в Finder",
            "nav.home": "Главная",
            "nav.preview": "Предпросмотр",
            "nav.appearance": "Внешний вид",
            "nav.behaviors": "Поведение",
            "nav.ignoreFolders": "Игнорируемые папки",
            "nav.about": "О программе",

            "home.enableTitle": "Включите расширение «Быстрый просмотр»",
            "home.step1": "Откройте «Системные настройки → Основные → Объекты входа и расширения».",
            "home.step2": "Прокрутите вниз до раздела «Расширения» и нажмите кнопку (i) рядом с «Быстрый просмотр».",
            "home.step3": "Включите расширение «Folder Preview».",
            "home.step4": "В Finder выделите папку и нажмите Пробел или ⌘Y.",
            "home.openSettings": "Открыть настройки расширений",
            "home.refreshStatus": "Проверить статус",
            "home.registerExt": "Зарегистрировать расширение",
            "home.statusEnabled": "Расширение включено и готово",
            "home.statusRegistered": "Расширение зарегистрировано (включите в Системных настройках)",
            "home.statusUnknown": "Статус расширения проверяется",
            "home.previewFolder": "Открыть папку для предпросмотра…",
            "home.testHint": "Вы можете протестировать окно предпросмотра прямо здесь или через Пробел в Finder.",

            "view.list": "Список",
            "view.icons": "Сетка",
            "view.dualColumns": "Две колонки",

            "sort.title": "Сортировка",
            "sort.name": "Имя",
            "sort.dateModified": "Дата изменения",
            "sort.dateCreated": "Дата создания",
            "sort.dateLastOpened": "Дата последнего открытия",
            "sort.dateAdded": "Дата добавления",
            "sort.size": "Размер",
            "sort.kind": "Тип",
            "sort.ascending": "По возрастанию",

            "size.small": "Малый",
            "size.regular": "Обычный",
            "size.large": "Крупный",

            "window.systemDefault": "По умолчанию (745×520)",
            "window.compact": "Компактное (960×660)",
            "window.standard": "Стандартное (1120×720)",
            "window.large": "Большое (1280×760)",

            "appearance.defaultView": "Режим просмотра по умолчанию",
            "appearance.iconSize": "Размер миниатюр",
            "appearance.rowHeight": "Высота строки",
            "appearance.textSize": "Размер текста",
            "appearance.showToolbar": "Показывать панель инструментов",
            "appearance.showPathBar": "Показывать строку пути",
            "appearance.windowSize": "Размер окна",

            "behaviors.showHidden": "Показывать скрытые файлы",
            "behaviors.keepFoldersOnTop": "Папки всегда сверху",
            "behaviors.expandAll": "Раскрывать вложенные папки",
            "behaviors.folderDepth": "Глубина сканирования папок",
            "behaviors.doubleClickOpen": "Двойной клик для открытия файлов",
            "behaviors.depthLevel": "уровн.",

            "ignore.description": "Папки с этими именами не будут раскрываться при предпросмотре.",
            "ignore.placeholder": "Имя папки (например, node_modules)",
            "ignore.add": "Добавить",
            "ignore.remove": "Удалить",

            "action.open": "Открыть",
            "action.openWith": "Открыть в",
            "action.getInfo": "Свойства",
            "action.finderInfo": "Свойства в Finder",
            "action.showInFinder": "Показать в Finder",
            "action.moveToTrash": "Удалить в корзину",
            "action.copy": "Копировать",
            "action.copyPath": "Копировать путь",
            "action.ignoreFolder": "Игнорировать папку",
            "action.refresh": "Обновить",
            "action.back": "Назад",
            "action.forward": "Вперёд",
            "action.chooseFolder": "Выбрать папку…",

            "col.name": "Имя",
            "col.modified": "Изменён",
            "col.created": "Создан",
            "col.size": "Размер",
            "col.kind": "Тип",
            "col.dimensions": "Размеры",

            "preview.emptyFolder": "Пустая папка",
            "preview.loading": "Загрузка…",
            "preview.searchPlaceholder": "Фильтр файлов…",
            "preview.selectPrompt": "Выберите файл или папку для просмотра",
            "preview.itemsCount": "элемент(ов)",
            "preview.foldersCount": "Папок",
            "preview.filesCount": "файлов",
            "preview.deleteConfirmTitle": "Переместить в корзину?",
            "preview.deleteConfirmBody": "Выбранные объекты будут перемещены в Корзину.",
            "preview.cancel": "Отмена",
            "preview.delete": "В корзину",
            "preview.errorTitle": "Не удалось выполнить действие",

            "info.title": "Свойства объекта",
            "info.general": "Основные",
            "info.kind": "Тип",
            "info.size": "Размер",
            "info.location": "Расположение",
            "info.created": "Создан",
            "info.modified": "Изменён",
            "info.lastOpened": "Открыт",
            "info.dimensions": "Размеры",
            "info.permissions": "Права доступа",
            "info.contents": "Содержимое",
            "info.close": "Закрыть",
            "about.description": "Нативное приложение на Swift для быстрого просмотра содержимого папок в Finder через расширение Quick Look."
        ]

        let en: [String: String] = [
            "app.title": "Folder Preview",
            "app.subtitle": "Quick Look Extension for Previewing Folders",
            "nav.home": "Home",
            "nav.preview": "Preview",
            "nav.appearance": "Appearance",
            "nav.behaviors": "Behaviors",
            "nav.ignoreFolders": "Ignore Folders",
            "nav.about": "About",

            "home.enableTitle": "Enable Quick Look Extension",
            "home.step1": "Open System Settings → General → Login Items & Extensions.",
            "home.step2": "Scroll down to Extensions and click the info button next to Quick Look.",
            "home.step3": "Enable the Folder Preview extension.",
            "home.step4": "Select any folder in Finder and press Spacebar or ⌘Y.",
            "home.openSettings": "Open Extensions Settings",
            "home.refreshStatus": "Check Status",
            "home.registerExt": "Register Extension",
            "home.statusEnabled": "Extension is enabled and ready",
            "home.statusRegistered": "Extension registered (enable in System Settings)",
            "home.statusUnknown": "Checking extension status",
            "home.previewFolder": "Preview a Folder…",
            "home.testHint": "Test the folder preview window directly here or via Spacebar in Finder.",

            "view.list": "as List",
            "view.icons": "as Icons",
            "view.dualColumns": "as Dual Columns",

            "sort.title": "Sort By",
            "sort.name": "Name",
            "sort.dateModified": "Date Modified",
            "sort.dateCreated": "Date Created",
            "sort.dateLastOpened": "Date Last Opened",
            "sort.dateAdded": "Date Added",
            "sort.size": "Size",
            "sort.kind": "Kind",
            "sort.ascending": "Ascending",

            "size.small": "Small",
            "size.regular": "Regular",
            "size.large": "Large",

            "window.systemDefault": "System Default (745×520)",
            "window.compact": "Compact (960×660)",
            "window.standard": "Standard (1120×720)",
            "window.large": "Large (1280×760)",

            "appearance.defaultView": "Default View Mode",
            "appearance.iconSize": "Icon Size",
            "appearance.rowHeight": "Row Height",
            "appearance.textSize": "Text Size",
            "appearance.showToolbar": "Show Toolbar",
            "appearance.showPathBar": "Show Path Bar",
            "appearance.windowSize": "Window Size",

            "behaviors.showHidden": "Show Hidden Files",
            "behaviors.keepFoldersOnTop": "Keep Folders on Top",
            "behaviors.expandAll": "Expand All Child Folders",
            "behaviors.folderDepth": "Folder Depth",
            "behaviors.doubleClickOpen": "Double-click to open files",
            "behaviors.depthLevel": "levels",

            "ignore.description": "Folders with these names will be excluded from expanded previews.",
            "ignore.placeholder": "Folder name (e.g. node_modules)",
            "ignore.add": "Add",
            "ignore.remove": "Remove",

            "action.open": "Open",
            "action.openWith": "Open With",
            "action.getInfo": "Get Info",
            "action.finderInfo": "Finder Get Info",
            "action.showInFinder": "Show in Finder",
            "action.moveToTrash": "Move to Trash",
            "action.copy": "Copy",
            "action.copyPath": "Copy Path",
            "action.ignoreFolder": "Ignore Folder",
            "action.refresh": "Refresh",
            "action.back": "Back",
            "action.forward": "Forward",
            "action.chooseFolder": "Choose Folder…",

            "col.name": "Name",
            "col.modified": "Date Modified",
            "col.created": "Date Created",
            "col.size": "Size",
            "col.kind": "Kind",
            "col.dimensions": "Dimensions",

            "preview.emptyFolder": "Empty Folder",
            "preview.loading": "Loading…",
            "preview.searchPlaceholder": "Filter files…",
            "preview.selectPrompt": "Select a file or folder to inspect",
            "preview.itemsCount": "items",
            "preview.foldersCount": "Folders",
            "preview.filesCount": "files",
            "preview.deleteConfirmTitle": "Move to Trash?",
            "preview.deleteConfirmBody": "Selected items will be moved to the Trash.",
            "preview.cancel": "Cancel",
            "preview.delete": "Move to Trash",
            "preview.errorTitle": "Action Failed",

            "info.title": "Get Info",
            "info.general": "General",
            "info.kind": "Kind",
            "info.size": "Size",
            "info.location": "Location",
            "info.created": "Created",
            "info.modified": "Modified",
            "info.lastOpened": "Last Opened",
            "info.dimensions": "Dimensions",
            "info.permissions": "Permissions",
            "info.contents": "Contents",
            "info.close": "Close",
            "about.description": "Native Swift macOS app and Quick Look extension for previewing folders directly in Finder."
        ]

        if isRussian, let val = ru[key] {
            return val
        }
        return en[key] ?? key
    }
}

final class FolderSettings: ObservableObject {
    static let shared = FolderSettings()
    static let appGroupID = "group.com.folderpreview.app"

    private let defaults: UserDefaults
    private var isReloading = false

    private struct Snapshot: Codable {
        var viewStyle: String
        var sortOption: String
        var sortAscending: Bool
        var iconSize: Double
        var rowHeightPreset: String
        var textSizePreset: String
        var windowSizePreset: String
        var showHiddenFiles: Bool
        var keepFoldersOnTop: Bool
        var expandAllChildFolders: Bool
        var folderDepth: Int
        var showToolbar: Bool
        var showPathBar: Bool
        var doubleClickToOpen: Bool
        var ignoredFolders: [String]
    }

    private static var sharedSettingsURL: URL? {
        if let pw = getpwuid(getuid()), let homeC = pw.pointee.pw_dir {
            let realHome = URL(fileURLWithPath: String(cString: homeC), isDirectory: true)
            return realHome
                .appendingPathComponent("Library/Application Support/FolderPreview", isDirectory: true)
                .appendingPathComponent("settings.json")
        }
        return nil
    }

    @Published var viewStyle: ViewStyle {
        didSet { save("viewStyle", viewStyle.rawValue) }
    }
    @Published var sortOption: SortOption {
        didSet { save("sortOption", sortOption.rawValue) }
    }
    @Published var sortAscending: Bool {
        didSet { save("sortAscending", sortAscending) }
    }
    @Published var iconSize: Double {
        didSet { save("iconSize", iconSize) }
    }
    @Published var rowHeightPreset: SizePreset {
        didSet { save("rowHeightPreset", rowHeightPreset.rawValue) }
    }
    @Published var textSizePreset: SizePreset {
        didSet { save("textSizePreset", textSizePreset.rawValue) }
    }
    @Published var windowSizePreset: WindowSizePreset {
        didSet { save("windowSizePreset", windowSizePreset.rawValue) }
    }
    @Published var showHiddenFiles: Bool {
        didSet { save("showHiddenFiles", showHiddenFiles) }
    }
    @Published var keepFoldersOnTop: Bool {
        didSet { save("keepFoldersOnTop", keepFoldersOnTop) }
    }
    @Published var expandAllChildFolders: Bool {
        didSet { save("expandAllChildFolders", expandAllChildFolders) }
    }
    @Published var folderDepth: Int {
        didSet { save("folderDepth", folderDepth) }
    }
    @Published var showToolbar: Bool {
        didSet { save("showToolbar", showToolbar) }
    }
    @Published var showPathBar: Bool {
        didSet { save("showPathBar", showPathBar) }
    }
    @Published var doubleClickToOpen: Bool {
        didSet { save("doubleClickToOpen", doubleClickToOpen) }
    }
    @Published var ignoredFolders: [String] {
        didSet { save("ignoredFolders", ignoredFolders) }
    }

    private init() {
        let suite = UserDefaults(suiteName: Self.appGroupID) ?? UserDefaults.standard
        self.defaults = suite

        let snapshot = Self.readSnapshot()
        self.viewStyle = ViewStyle(rawValue: snapshot?.viewStyle ?? suite.string(forKey: "viewStyle") ?? "") ?? .list
        self.sortOption = SortOption(rawValue: snapshot?.sortOption ?? suite.string(forKey: "sortOption") ?? "") ?? .name
        self.sortAscending = snapshot?.sortAscending ?? (suite.object(forKey: "sortAscending") as? Bool ?? true)
        let storedIconSize = snapshot?.iconSize ?? suite.double(forKey: "iconSize")
        self.iconSize = storedIconSize > 0 ? storedIconSize : SizePreset.regular.iconPoints
        self.rowHeightPreset = SizePreset(rawValue: snapshot?.rowHeightPreset ?? suite.string(forKey: "rowHeightPreset") ?? "") ?? .regular
        self.textSizePreset = SizePreset(rawValue: snapshot?.textSizePreset ?? suite.string(forKey: "textSizePreset") ?? "") ?? .regular
        self.windowSizePreset = WindowSizePreset(rawValue: snapshot?.windowSizePreset ?? suite.string(forKey: "windowSizePreset") ?? "") ?? .systemDefault
        self.showHiddenFiles = snapshot?.showHiddenFiles ?? (suite.object(forKey: "showHiddenFiles") as? Bool ?? false)
        self.keepFoldersOnTop = snapshot?.keepFoldersOnTop ?? (suite.object(forKey: "keepFoldersOnTop") as? Bool ?? true)
        self.expandAllChildFolders = snapshot?.expandAllChildFolders ?? (suite.object(forKey: "expandAllChildFolders") as? Bool ?? false)
        let storedDepth = snapshot?.folderDepth ?? suite.integer(forKey: "folderDepth")
        self.folderDepth = storedDepth > 0 ? storedDepth : 3
        self.showToolbar = snapshot?.showToolbar ?? (suite.object(forKey: "showToolbar") as? Bool ?? true)
        self.showPathBar = snapshot?.showPathBar ?? (suite.object(forKey: "showPathBar") as? Bool ?? true)
        self.doubleClickToOpen = snapshot?.doubleClickToOpen ?? (suite.object(forKey: "doubleClickToOpen") as? Bool ?? true)
        self.ignoredFolders = snapshot?.ignoredFolders ?? suite.stringArray(forKey: "ignoredFolders") ?? ["node_modules", ".git", "DerivedData", ".build"]
    }

    private func save(_ key: String, _ value: Any?) {
        guard !isReloading else { return }
        defaults.set(value, forKey: key)
        UserDefaults.standard.set(value, forKey: key)
        writeSnapshot()
    }

    private static func readSnapshot() -> Snapshot? {
        guard let url = sharedSettingsURL,
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    private func writeSnapshot() {
        guard let url = Self.sharedSettingsURL else { return }
        let snapshot = Snapshot(
            viewStyle: viewStyle.rawValue,
            sortOption: sortOption.rawValue,
            sortAscending: sortAscending,
            iconSize: iconSize,
            rowHeightPreset: rowHeightPreset.rawValue,
            textSizePreset: textSizePreset.rawValue,
            windowSizePreset: windowSizePreset.rawValue,
            showHiddenFiles: showHiddenFiles,
            keepFoldersOnTop: keepFoldersOnTop,
            expandAllChildFolders: expandAllChildFolders,
            folderDepth: folderDepth,
            showToolbar: showToolbar,
            showPathBar: showPathBar,
            doubleClickToOpen: doubleClickToOpen,
            ignoredFolders: ignoredFolders
        )
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            // Best-effort sync to shared file
        }
    }

    func reloadFromDisk() {
        isReloading = true
        defer { isReloading = false }

        if let snapshot = Self.readSnapshot() {
            if let style = ViewStyle(rawValue: snapshot.viewStyle) { viewStyle = style }
            if let sort = SortOption(rawValue: snapshot.sortOption) { sortOption = sort }
            sortAscending = snapshot.sortAscending
            if snapshot.iconSize > 0 { iconSize = snapshot.iconSize }
            if let row = SizePreset(rawValue: snapshot.rowHeightPreset) { rowHeightPreset = row }
            if let txt = SizePreset(rawValue: snapshot.textSizePreset) { textSizePreset = txt }
            if let win = WindowSizePreset(rawValue: snapshot.windowSizePreset) { windowSizePreset = win }
            showHiddenFiles = snapshot.showHiddenFiles
            keepFoldersOnTop = snapshot.keepFoldersOnTop
            expandAllChildFolders = snapshot.expandAllChildFolders
            if snapshot.folderDepth > 0 { folderDepth = snapshot.folderDepth }
            showToolbar = snapshot.showToolbar
            showPathBar = snapshot.showPathBar
            doubleClickToOpen = snapshot.doubleClickToOpen
            ignoredFolders = snapshot.ignoredFolders
            return
        }

        defaults.synchronize()
        if let raw = defaults.string(forKey: "viewStyle"), let style = ViewStyle(rawValue: raw) {
            viewStyle = style
        }
        if let raw = defaults.string(forKey: "sortOption"), let sort = SortOption(rawValue: raw) {
            sortOption = sort
        }
        if let asc = defaults.object(forKey: "sortAscending") as? Bool {
            sortAscending = asc
        }
        let storedIcon = defaults.double(forKey: "iconSize")
        if storedIcon > 0 {
            iconSize = storedIcon
        }
        if let raw = defaults.string(forKey: "rowHeightPreset"), let row = SizePreset(rawValue: raw) {
            rowHeightPreset = row
        }
        if let raw = defaults.string(forKey: "textSizePreset"), let txt = SizePreset(rawValue: raw) {
            textSizePreset = txt
        }
        if let raw = defaults.string(forKey: "windowSizePreset"), let win = WindowSizePreset(rawValue: raw) {
            windowSizePreset = win
        }
        if let hidden = defaults.object(forKey: "showHiddenFiles") as? Bool {
            showHiddenFiles = hidden
        }
        if let top = defaults.object(forKey: "keepFoldersOnTop") as? Bool {
            keepFoldersOnTop = top
        }
        if let exp = defaults.object(forKey: "expandAllChildFolders") as? Bool {
            expandAllChildFolders = exp
        }
        let depth = defaults.integer(forKey: "folderDepth")
        if depth > 0 {
            folderDepth = depth
        }
        if let tb = defaults.object(forKey: "showToolbar") as? Bool {
            showToolbar = tb
        }
        if let pb = defaults.object(forKey: "showPathBar") as? Bool {
            showPathBar = pb
        }
        if let dbl = defaults.object(forKey: "doubleClickToOpen") as? Bool {
            doubleClickToOpen = dbl
        }
        if let ignored = defaults.stringArray(forKey: "ignoredFolders") {
            ignoredFolders = ignored
        }
    }

    func addIgnoredFolder(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !ignoredFolders.contains(trimmed) else { return }
        ignoredFolders.append(trimmed)
    }

    func removeIgnoredFolder(_ name: String) {
        ignoredFolders.removeAll { $0 == name }
    }

    /// Exact list row height rule from Extension `0x100075f94` (`__const 0x1000d5688`).
    var effectiveRowHeight: CGFloat {
        if rowHeightPreset == .large {
            return 36.0
        }
        let regularByTextSize: [CGFloat] = [20.0, 20.0, 20.0, 21.0, 22.0, 23.0]
        return regularByTextSize[min(max(textSizePreset.textSizeIndex, 0), regularByTextSize.count - 1)]
    }

    struct GridTileMetrics {
        let tileWidth: CGFloat
        let tileHeight: CGFloat
        let iconPadding: CGFloat
        let labelSpacing: CGFloat
    }

    /// Exact grid tile formula from Extension `0x1000698f8` (`__const 0x1000d5420..0x1000d5568`).
    func gridTileMetrics() -> GridTileMetrics {
        let iconBuckets: [Double] = [40, 64, 96, 128, 156, 200]
        let baseWidths: [CGFloat] = [110, 110, 120, 156, 184, 240]
        let iconPads: [CGFloat] = [8, 8, 12, 20, 24, 24]
        let labelSpacings: [CGFloat] = [2, 2, 4, 4, 6, 6]
        let titleHeights: [CGFloat] = [12, 12, 13, 14, 15, 16]
        let infoHeights: [CGFloat] = [28, 28, 30, 32, 36, 40]
        let widthAdjustments: [CGFloat] = [-4, -4, 0, 4, 8, 12]

        var iconIdx = 1
        var bestDist = Double.greatestFiniteMagnitude
        for (i, candidate) in iconBuckets.enumerated() {
            let dist = abs(candidate - iconSize)
            if dist < bestDist {
                bestDist = dist
                iconIdx = i
            }
        }
        let txtIdx = min(max(textSizePreset.textSizeIndex, 0), 5)

        let width = baseWidths[iconIdx] + widthAdjustments[txtIdx]
        let height = titleHeights[txtIdx] + iconPads[iconIdx] + CGFloat(iconSize) + labelSpacings[txtIdx] + infoHeights[txtIdx] + 2.0
        return GridTileMetrics(
            tileWidth: width,
            tileHeight: height,
            iconPadding: iconPads[iconIdx],
            labelSpacing: labelSpacings[txtIdx]
        )
    }
}
