import AppKit
import PDFKit
import QuickLookThumbnailing
import SwiftUI
import UniformTypeIdentifiers

final class FolderPreviewViewModel: ObservableObject {
    @Published var rootURL: URL
    @Published var currentURL: URL
    @Published var items: [FolderItem] = [] {
        didSet { rebuildDerivedCaches() }
    }
    @Published var selectedIDs: Set<URL> = []
    @Published var expandedFolderIDs: Set<URL> = [] {
        didSet { rebuildVisibleRowsOnly() }
    }
    @Published var searchText: String = "" {
        didSet { rebuildDerivedCaches() }
    }
    @Published var isLoading: Bool = false
    @Published var totalFiles: Int = 0
    @Published var totalFolders: Int = 0
    @Published var totalBytes: Int64 = 0

    @Published private(set) var visibleListRows: [FolderItem] = []
    @Published private(set) var visibleGridItems: [FolderItem] = []

    @Published var infoItem: FolderItem?
    @Published var pendingTrashItems: [FolderItem] = []
    @Published var showTrashAlert: Bool = false
    @Published var actionErrorMessage: String?
    @Published var showErrorAlert: Bool = false

    private var itemByID: [URL: FolderItem] = [:]
    private var backStack: [URL] = []
    private var forwardStack: [URL] = []
    private var scanGeneration: Int = 0
    private var lastClickID: URL?
    private var lastClickTimestamp: TimeInterval = 0

    let settings: FolderSettings

    init(folderURL: URL, settings: FolderSettings = .shared) {
        self.rootURL = folderURL
        self.currentURL = folderURL
        self.settings = settings
    }

    var canGoBack: Bool { !backStack.isEmpty }
    var canGoForward: Bool { !forwardStack.isEmpty }

    var selectedItems: [FolderItem] {
        selectedIDs.compactMap { itemByID[$0] }
    }

    var primarySelectedItem: FolderItem? {
        guard let firstID = selectedIDs.first else { return nil }
        return itemByID[firstID]
    }

    var filteredItems: [FolderItem] {
        visibleGridItems
    }

    func handleClick(on item: FolderItem) {
        let now = ProcessInfo.processInfo.systemUptime
        let isDoubleClick = (lastClickID == item.id) && (now - lastClickTimestamp <= NSEvent.doubleClickInterval)
        if selectedIDs != [item.id] {
            selectedIDs = [item.id]
        }
        if isDoubleClick {
            lastClickID = nil
            lastClickTimestamp = 0
            openItem(item)
        } else {
            lastClickID = item.id
            lastClickTimestamp = now
        }
    }

    private func rebuildDerivedCaches() {
        var map: [URL: FolderItem] = [:]
        func index(_ list: [FolderItem]) {
            for node in list {
                map[node.id] = node
                if let children = node.children {
                    index(children)
                }
            }
        }
        index(items)
        itemByID = map

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        visibleGridItems = query.isEmpty ? items : filterItems(items, query: query)
        rebuildVisibleRowsOnly()
    }

    private func rebuildVisibleRowsOnly() {
        var flat: [FolderItem] = []
        func flatten(_ nodes: [FolderItem]) {
            for node in nodes {
                flat.append(node)
                if node.isExpandableFolder && expandedFolderIDs.contains(node.id),
                   let children = node.children {
                    flatten(children)
                }
            }
        }
        flatten(visibleGridItems)
        visibleListRows = flat
    }

    var pathComponents: [URL] {
        var chain: [URL] = []
        var cursor = currentURL.standardizedFileURL
        let rootStd = rootURL.standardizedFileURL
        while true {
            chain.append(cursor)
            if cursor.path == rootStd.path || cursor.path == "/" {
                break
            }
            let parent = cursor.deletingLastPathComponent()
            if parent.path == cursor.path {
                break
            }
            cursor = parent
        }
        return chain.reversed()
    }

    func load(url: URL? = nil, pushHistory: Bool = false) {
        if let url, url.standardizedFileURL != currentURL.standardizedFileURL {
            if pushHistory {
                backStack.append(currentURL)
                forwardStack.removeAll()
            }
            currentURL = url
        }

        settings.reloadFromDisk()
        scanGeneration += 1
        let generation = scanGeneration
        let targetURL = currentURL
        let showHidden = settings.showHiddenFiles
        let keepTop = settings.keepFoldersOnTop
        let sortOpt = settings.sortOption
        let asc = settings.sortAscending
        let maxDepth = settings.folderDepth
        let expandAll = settings.expandAllChildFolders
        let ignored = Set(settings.ignoredFolders)

        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = FolderScanner.scan(
                folderURL: targetURL,
                showHidden: showHidden,
                keepFoldersOnTop: keepTop,
                sortOption: sortOpt,
                ascending: asc,
                maxDepth: maxDepth,
                expandAll: expandAll,
                ignoredFolders: ignored
            )
            DispatchQueue.main.async {
                guard let self, self.scanGeneration == generation else { return }
                self.items = result.items
                self.totalFiles = result.totalFiles
                self.totalFolders = result.totalFolders
                self.totalBytes = result.totalBytes
                self.isLoading = false
                if expandAll {
                    self.expandedFolderIDs = self.collectFolderIDs(from: result.items)
                }
                if self.selectedIDs.isEmpty, let first = result.items.first {
                    self.selectedIDs = [first.id]
                } else {
                    let valid = self.collectAllIDs(from: result.items)
                    self.selectedIDs = self.selectedIDs.intersection(valid)
                }
            }
        }
    }

    func goBack() {
        guard let prev = backStack.popLast() else { return }
        forwardStack.append(currentURL)
        currentURL = prev
        selectedIDs.removeAll()
        load(pushHistory: false)
    }

    func goForward() {
        guard let next = forwardStack.popLast() else { return }
        backStack.append(currentURL)
        currentURL = next
        selectedIDs.removeAll()
        load(pushHistory: false)
    }

    func navigateTo(_ folderURL: URL) {
        selectedIDs.removeAll()
        load(url: folderURL, pushHistory: true)
    }

    func toggleExpand(for item: FolderItem) {
        guard item.isExpandableFolder else { return }
        if expandedFolderIDs.contains(item.id) {
            expandedFolderIDs.remove(item.id)
            return
        }
        expandedFolderIDs.insert(item.id)
        if item.children == nil {
            let showHidden = settings.showHiddenFiles
            let keepTop = settings.keepFoldersOnTop
            let sortOpt = settings.sortOption
            let asc = settings.sortAscending
            let nextDepth = item.depth + 1
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let children = FolderScanner.scanImmediateChildren(
                    of: item.url,
                    depth: nextDepth,
                    showHidden: showHidden,
                    keepFoldersOnTop: keepTop,
                    sortOption: sortOpt,
                    ascending: asc
                )
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.items = self.updatingChildren(in: self.items, targetID: item.id, children: children)
                }
            }
        }
    }

    func openItem(_ item: FolderItem) {
        if item.isExpandableFolder {
            navigateTo(item.url)
        } else {
            FileActions.openFile(item.url)
        }
    }

    func showInfo(for item: FolderItem) {
        infoItem = item
    }

    func requestTrash(for targets: [FolderItem]) {
        guard !targets.isEmpty else { return }
        pendingTrashItems = targets
        showTrashAlert = true
    }

    func confirmTrash() {
        let urls = pendingTrashItems.map(\.url)
        pendingTrashItems = []
        do {
            try FileActions.moveToTrash(urls)
            selectedIDs.removeAll()
            load(pushHistory: false)
        } catch {
            actionErrorMessage = error.localizedDescription
            showErrorAlert = true
        }
    }

    func ignoreFolder(_ item: FolderItem) {
        guard item.isExpandableFolder else { return }
        settings.addIgnoredFolder(item.url.lastPathComponent)
        load(pushHistory: false)
    }

    private func filterItems(_ list: [FolderItem], query: String) -> [FolderItem] {
        var out: [FolderItem] = []
        for item in list {
            let matchesSelf = item.name.localizedCaseInsensitiveContains(query)
            let matchedChildren = item.children.map { filterItems($0, query: query) } ?? []
            if matchesSelf || !matchedChildren.isEmpty {
                var copy = item
                copy.children = matchedChildren.isEmpty ? item.children : matchedChildren
                out.append(copy)
            }
        }
        return out
    }

    private func updatingChildren(in list: [FolderItem], targetID: URL, children: [FolderItem]) -> [FolderItem] {
        list.map { node in
            if node.id == targetID {
                var updated = node
                updated.children = children
                return updated
            } else if let sub = node.children {
                var updated = node
                updated.children = updatingChildren(in: sub, targetID: targetID, children: children)
                return updated
            }
            return node
        }
    }

    private func collectFolderIDs(from list: [FolderItem]) -> Set<URL> {
        var ids: Set<URL> = []
        for item in list where item.isExpandableFolder {
            ids.insert(item.id)
            if let children = item.children {
                ids.formUnion(collectFolderIDs(from: children))
            }
        }
        return ids
    }

    private func collectAllIDs(from list: [FolderItem]) -> Set<URL> {
        var ids: Set<URL> = []
        for item in list {
            ids.insert(item.id)
            if let children = item.children {
                ids.formUnion(collectAllIDs(from: children))
            }
        }
        return ids
    }
}

struct FolderPreviewView: View {
    @ObservedObject var viewModel: FolderPreviewViewModel
    @ObservedObject var settings: FolderSettings
    var onChooseFolder: (() -> Void)? = nil

    @State private var showSettingsPopover = false

    init(viewModel: FolderPreviewViewModel, onChooseFolder: (() -> Void)? = nil) {
        self.viewModel = viewModel
        self.settings = viewModel.settings
        self.onChooseFolder = onChooseFolder
    }

    var body: some View {
        VStack(spacing: 0) {
            if settings.showToolbar {
                toolbarView
                Divider()
            }

            contentView
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if settings.showPathBar {
                Divider()
                pathBarView
            }

            Divider()
            statusBarView
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            viewModel.load(pushHistory: false)
        }
        .onChange(of: settings.sortOption) { _ in viewModel.load(pushHistory: false) }
        .onChange(of: settings.sortAscending) { _ in viewModel.load(pushHistory: false) }
        .onChange(of: settings.showHiddenFiles) { _ in viewModel.load(pushHistory: false) }
        .onChange(of: settings.keepFoldersOnTop) { _ in viewModel.load(pushHistory: false) }
        .onChange(of: settings.expandAllChildFolders) { _ in viewModel.load(pushHistory: false) }
        .onChange(of: settings.folderDepth) { _ in viewModel.load(pushHistory: false) }
        .sheet(item: $viewModel.infoItem) { item in
            FileInfoSheetView(
                item: item,
                onOpen: { viewModel.openItem(item) },
                onShowInFinder: { FileActions.showInFinder([item.url]) },
                onMoveToTrash: {
                    viewModel.infoItem = nil
                    viewModel.requestTrash(for: [item])
                },
                onClose: { viewModel.infoItem = nil }
            )
        }
        .alert(L10n.tr("preview.deleteConfirmTitle"), isPresented: $viewModel.showTrashAlert) {
            Button(L10n.tr("preview.cancel"), role: .cancel) {
                viewModel.pendingTrashItems = []
            }
            Button(L10n.tr("preview.delete"), role: .destructive) {
                viewModel.confirmTrash()
            }
        } message: {
            Text(L10n.tr("preview.deleteConfirmBody"))
        }
        .alert(L10n.tr("preview.errorTitle"), isPresented: $viewModel.showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.actionErrorMessage ?? "")
        }
    }

    // MARK: - Toolbar

    private var toolbarView: some View {
        HStack(spacing: 8) {
            HStack(spacing: 2) {
                Button {
                    viewModel.goBack()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .disabled(!viewModel.canGoBack)
                .help(L10n.tr("action.back"))

                Button {
                    viewModel.goForward()
                } label: {
                    Image(systemName: "chevron.forward")
                }
                .disabled(!viewModel.canGoForward)
                .help(L10n.tr("action.forward"))
            }
            .buttonStyle(.bordered)

            HStack(spacing: 6) {
                Image(nsImage: ThumbnailService.shared.cachedOrSystemIcon(for: viewModel.currentURL, size: 18))
                    .resizable()
                    .frame(width: 16, height: 16)
                Text(viewModel.currentURL.lastPathComponent)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(minWidth: 70, alignment: .leading)

            if let onChooseFolder {
                Button {
                    onChooseFolder()
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .buttonStyle(.bordered)
                .help(L10n.tr("action.chooseFolder"))
            }

            Spacer(minLength: 4)

            Picker("", selection: $settings.viewStyle) {
                ForEach(ViewStyle.allCases) { style in
                    Image(systemName: style.systemImage)
                        .tag(style)
                        .help(style.localizedTitle)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: 112)

            if settings.viewStyle == .icons {
                HStack(spacing: 4) {
                    Image(systemName: "photo")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Slider(value: $settings.iconSize, in: 40...200, step: 4)
                        .frame(width: 78)
                        .help(L10n.tr("appearance.iconSize"))
                }
            }

            Menu {
                ForEach(SortOption.allCases) { option in
                    Button {
                        if settings.sortOption == option {
                            settings.sortAscending.toggle()
                        } else {
                            settings.sortOption = option
                        }
                    } label: {
                        HStack {
                            Text(option.localizedTitle)
                            if settings.sortOption == option {
                                Image(systemName: settings.sortAscending ? "chevron.up" : "chevron.down")
                            }
                        }
                    }
                }
                Divider()
                Toggle(L10n.tr("sort.ascending"), isOn: $settings.sortAscending)
                Toggle(L10n.tr("behaviors.keepFoldersOnTop"), isOn: $settings.keepFoldersOnTop)
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 28)
            .help(L10n.tr("sort.title"))

            HStack(spacing: 4) {
                Button {
                    if let item = viewModel.primarySelectedItem {
                        viewModel.openItem(item)
                    }
                } label: {
                    Image(systemName: "arrow.up.forward.app")
                }
                .disabled(viewModel.primarySelectedItem == nil)
                .help(L10n.tr("action.open"))

                Button {
                    if let item = viewModel.primarySelectedItem {
                        viewModel.showInfo(for: item)
                    }
                } label: {
                    Image(systemName: "info.circle")
                }
                .disabled(viewModel.primarySelectedItem == nil)
                .keyboardShortcut("i", modifiers: .command)
                .help(L10n.tr("action.getInfo"))

                Button {
                    let urls = viewModel.selectedItems.map(\.url)
                    if !urls.isEmpty {
                        FileActions.showInFinder(urls)
                    } else {
                        FileActions.showInFinder([viewModel.currentURL])
                    }
                } label: {
                    Image(systemName: "folder")
                }
                .keyboardShortcut("r", modifiers: .command)
                .help(L10n.tr("action.showInFinder"))

                Button {
                    viewModel.requestTrash(for: viewModel.selectedItems)
                } label: {
                    Image(systemName: "trash")
                }
                .disabled(viewModel.selectedItems.isEmpty)
                .keyboardShortcut(.delete, modifiers: .command)
                .help(L10n.tr("action.moveToTrash"))
            }
            .buttonStyle(.bordered)

            TextField(L10n.tr("preview.searchPlaceholder"), text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 105)

            Button {
                showSettingsPopover.toggle()
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.bordered)
            .popover(isPresented: $showSettingsPopover) {
                QuickPreviewSettingsPopover(settings: settings)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
    }

    // MARK: - Content Area

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading && viewModel.items.isEmpty {
            VStack(spacing: 10) {
                ProgressView()
                Text(L10n.tr("preview.loading"))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.visibleGridItems.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "folder")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary)
                Text(L10n.tr("preview.emptyFolder"))
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            switch settings.viewStyle {
            case .list:
                FolderListView(viewModel: viewModel, settings: settings)
            case .icons:
                FolderGridView(viewModel: viewModel, settings: settings)
            case .dualColumns:
                FolderDualColumnView(viewModel: viewModel, settings: settings)
            }
        }
    }

    // MARK: - Path Bar

    private var pathBarView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(viewModel.pathComponents.enumerated()), id: \.element) { index, url in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Button {
                        viewModel.navigateTo(url)
                    } label: {
                        HStack(spacing: 4) {
                            Image(nsImage: ThumbnailService.shared.cachedOrSystemIcon(for: url, size: 14))
                                .resizable()
                                .frame(width: 14, height: 14)
                            Text(url.lastPathComponent.isEmpty ? "/" : url.lastPathComponent)
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            url.standardizedFileURL == viewModel.currentURL.standardizedFileURL
                            ? Color.accentColor.opacity(0.14)
                            : Color.clear
                        )
                        .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(L10n.tr("action.showInFinder")) {
                            FileActions.showInFinder([url])
                        }
                        Button(L10n.tr("action.copyPath")) {
                            FileActions.copyPaths([url])
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))
    }

    // MARK: - Status Bar

    private var statusBarView: some View {
        HStack {
            let formattedBytes = ByteCountFormatter.string(fromByteCount: viewModel.totalBytes, countStyle: .file)
            Text("\(L10n.tr("preview.foldersCount")): \(viewModel.totalFolders) • \(L10n.tr("preview.filesCount")): \(viewModel.totalFiles) • \(formattedBytes)")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            if !settings.showToolbar {
                Button {
                    settings.showToolbar = true
                } label: {
                    Image(systemName: "menubar.rectangle")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help(L10n.tr("appearance.showToolbar"))
            }

            if let selected = viewModel.primarySelectedItem {
                Text(selected.name)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

// MARK: - List View

private struct FolderListView: View {
    @ObservedObject var viewModel: FolderPreviewViewModel
    @ObservedObject var settings: FolderSettings

    var body: some View {
        VStack(spacing: 0) {
            headerRow
            Divider()
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.visibleListRows) { item in
                        FolderListRow(
                            item: item,
                            isSelected: viewModel.selectedIDs.contains(item.id),
                            isExpanded: viewModel.expandedFolderIDs.contains(item.id),
                            rowHeight: settings.effectiveRowHeight,
                            textSize: settings.textSizePreset.textSizePoints,
                            onTap: { viewModel.handleClick(on: item) },
                            onToggleExpand: { viewModel.toggleExpand(for: item) }
                        )
                        .contextMenu {
                            ItemContextMenu(item: item, viewModel: viewModel)
                        }
                    }
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: 8) {
            SortableHeaderButton(title: L10n.tr("col.name"), option: .name, settings: settings)
                .frame(maxWidth: .infinity, alignment: .leading)
            SortableHeaderButton(title: L10n.tr("col.modified"), option: .dateModified, settings: settings)
                .frame(width: 130, alignment: .leading)
            SortableHeaderButton(title: L10n.tr("col.size"), option: .size, settings: settings)
                .frame(width: 78, alignment: .trailing)
            SortableHeaderButton(title: L10n.tr("col.kind"), option: .kind, settings: settings)
                .frame(width: 120, alignment: .leading)
            Text(L10n.tr("col.dimensions"))
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)
                .frame(width: 82, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct SortableHeaderButton: View {
    let title: String
    let option: SortOption
    @ObservedObject var settings: FolderSettings

    var body: some View {
        Button {
            if settings.sortOption == option {
                settings.sortAscending.toggle()
            } else {
                settings.sortOption = option
                settings.sortAscending = true
            }
        } label: {
            HStack(spacing: 4) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(settings.sortOption == option ? .primary : .secondary)
                if settings.sortOption == option {
                    Image(systemName: settings.sortAscending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private struct FolderListRow: View {
    let item: FolderItem
    let isSelected: Bool
    let isExpanded: Bool
    let rowHeight: CGFloat
    let textSize: CGFloat
    let onTap: () -> Void
    let onToggleExpand: () -> Void

    @State private var icon: NSImage?

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                if item.depth > 0 {
                    Spacer().frame(width: CGFloat(item.depth) * 16)
                }

                if item.isExpandableFolder {
                    Button(action: onToggleExpand) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .frame(width: 14, height: 14)
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer().frame(width: 14)
                }

                Image(nsImage: icon ?? ThumbnailService.shared.cachedOrPlaceholderIcon(for: item.url, isDirectory: item.isDirectory, size: rowHeight))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: max(16, rowHeight - 6), height: max(16, rowHeight - 6))

                Text(item.name)
                    .font(.system(size: textSize))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundColor(item.isHidden ? .secondary : (isSelected ? .white : .primary))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(item.formattedModifiedDate)
                .font(.system(size: max(10, textSize - 1)))
                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                .frame(width: 130, alignment: .leading)

            Text(item.formattedSize)
                .font(.system(size: max(10, textSize - 1)))
                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                .frame(width: 78, alignment: .trailing)

            Text(item.kind)
                .font(.system(size: max(10, textSize - 1)))
                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                .lineLimit(1)
                .frame(width: 120, alignment: .leading)

            Text(item.dimensions ?? "—")
                .font(.system(size: max(10, textSize - 1)))
                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                .frame(width: 82, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .frame(height: rowHeight)
        .background(isSelected ? Color.accentColor : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture(count: 1) {
            onTap()
        }
        .onAppear {
            ThumbnailService.shared.loadThumbnail(for: item.url, size: max(20, rowHeight)) { loaded in
                self.icon = loaded
            }
        }
    }
}

// MARK: - Grid / Icons View

private struct FolderGridView: View {
    @ObservedObject var viewModel: FolderPreviewViewModel
    @ObservedObject var settings: FolderSettings

    var body: some View {
        let metrics = settings.gridTileMetrics()
        let columns = [GridItem(.adaptive(minimum: metrics.tileWidth, maximum: metrics.tileWidth + 24), spacing: 12)]

        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(viewModel.visibleGridItems) { item in
                    FolderGridTile(
                        item: item,
                        iconSize: settings.iconSize,
                        textSize: settings.textSizePreset.textSizePoints,
                        metrics: metrics,
                        isSelected: viewModel.selectedIDs.contains(item.id),
                        onTap: { viewModel.handleClick(on: item) }
                    )
                    .contextMenu {
                        ItemContextMenu(item: item, viewModel: viewModel)
                    }
                }
            }
            .padding(14)
        }
    }
}

private struct FolderGridTile: View {
    let item: FolderItem
    let iconSize: Double
    let textSize: CGFloat
    let metrics: FolderSettings.GridTileMetrics
    let isSelected: Bool
    let onTap: () -> Void

    @State private var thumbnail: NSImage?
    @State private var thumbnailRequest: QLThumbnailGenerator.Request?

    var body: some View {
        VStack(spacing: metrics.labelSpacing) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.clear)
                Image(nsImage: thumbnail ?? ThumbnailService.shared.cachedOrPlaceholderIcon(for: item.url, isDirectory: item.isDirectory, size: iconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .cornerRadius(4)
                    .padding(metrics.iconPadding / 2)
            }
            .frame(width: iconSize + metrics.iconPadding, height: iconSize + metrics.iconPadding)

            Text(item.name)
                .font(.system(size: textSize))
                .lineLimit(2)
                .truncationMode(.middle)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(isSelected ? Color.accentColor : Color.clear)
                .foregroundColor(isSelected ? .white : (item.isHidden ? .secondary : .primary))
                .cornerRadius(4)

            if let dims = item.dimensions {
                Text(dims)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else if !item.isExpandableFolder {
                Text(item.formattedSize)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(4)
        .contentShape(Rectangle())
        .onTapGesture(count: 1) {
            onTap()
        }
        .onAppear {
            loadGridThumbnail()
        }
        .onChange(of: iconSize) { _ in
            loadGridThumbnail()
        }
        .onDisappear {
            ThumbnailService.shared.cancel(thumbnailRequest)
            thumbnailRequest = nil
        }
    }

    private func loadGridThumbnail() {
        ThumbnailService.shared.cancel(thumbnailRequest)
        thumbnailRequest = ThumbnailService.shared.loadThumbnail(for: item.url, size: iconSize) { loaded in
            self.thumbnail = loaded
        }
    }
}

// MARK: - Dual Columns View

private struct FolderDualColumnView: View {
    @ObservedObject var viewModel: FolderPreviewViewModel
    @ObservedObject var settings: FolderSettings

    var body: some View {
        HSplitView {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.visibleGridItems) { item in
                        DualColumnListRow(
                            item: item,
                            isSelected: viewModel.selectedIDs.contains(item.id),
                            rowHeight: settings.effectiveRowHeight,
                            textSize: settings.textSizePreset.textSizePoints,
                            onTap: { viewModel.handleClick(on: item) }
                        )
                        .contextMenu {
                            ItemContextMenu(item: item, viewModel: viewModel)
                        }
                    }
                }
            }
            .frame(minWidth: 240, idealWidth: 320)

            InspectorPreviewPane(
                item: viewModel.primarySelectedItem,
                onOpen: { item in viewModel.openItem(item) },
                onShowInfo: { item in viewModel.showInfo(for: item) },
                onMoveToTrash: { item in viewModel.requestTrash(for: [item]) }
            )
            .frame(minWidth: 260, maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct DualColumnListRow: View {
    let item: FolderItem
    let isSelected: Bool
    let rowHeight: CGFloat
    let textSize: CGFloat
    let onTap: () -> Void

    @State private var icon: NSImage?

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: icon ?? ThumbnailService.shared.cachedOrPlaceholderIcon(for: item.url, isDirectory: item.isDirectory, size: rowHeight))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: max(16, rowHeight - 6), height: max(16, rowHeight - 6))
            Text(item.name)
                .font(.system(size: textSize))
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundColor(isSelected ? .white : .primary)
            Spacer()
            if item.isExpandableFolder {
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
            } else {
                Text(item.formattedSize)
                    .font(.caption)
                    .foregroundColor(isSelected ? .white.opacity(0.85) : .secondary)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: rowHeight)
        .background(isSelected ? Color.accentColor : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture(count: 1) {
            onTap()
        }
        .onAppear {
            ThumbnailService.shared.loadThumbnail(for: item.url, size: max(20, rowHeight)) { loaded in
                self.icon = loaded
            }
        }
    }
}

private struct InspectorPreviewPane: View {
    let item: FolderItem?
    let onOpen: (FolderItem) -> Void
    let onShowInfo: (FolderItem) -> Void
    let onMoveToTrash: (FolderItem) -> Void

    @State private var loadedImage: NSImage?
    @State private var loadedText: String?
    @State private var loadedPDFThumbnail: NSImage?
    @State private var loadGeneration: Int = 0
    @State private var activeThumbRequest: QLThumbnailGenerator.Request?

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        if let item {
            ScrollView {
                VStack(alignment: .center, spacing: 14) {
                    previewVisual(for: item)
                        .frame(maxWidth: .infinity, minHeight: 170, maxHeight: 260)
                        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                        .cornerRadius(10)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.name)
                            .font(.headline)
                            .textSelection(.enabled)
                        Text(item.kind)
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Divider().padding(.vertical, 4)

                        if !item.isExpandableFolder {
                            metadataLine(L10n.tr("info.size"), item.formattedSize)
                        }
                        if let dims = item.dimensions {
                            metadataLine(L10n.tr("info.dimensions"), dims)
                        }
                        if let mod = item.dateModified {
                            metadataLine(L10n.tr("info.modified"), Self.dateFormatter.string(from: mod))
                        }
                        if let cre = item.dateCreated {
                            metadataLine(L10n.tr("info.created"), Self.dateFormatter.string(from: cre))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 8) {
                        Button(L10n.tr("action.open")) { onOpen(item) }
                        Button(L10n.tr("action.getInfo")) { onShowInfo(item) }
                        Button(L10n.tr("action.showInFinder")) { FileActions.showInFinder([item.url]) }
                        Button(role: .destructive) {
                            onMoveToTrash(item)
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .padding(16)
            }
            .onAppear { loadPreviewContent(for: item) }
            .onChange(of: item.id) { _ in loadPreviewContent(for: item) }
        } else {
            VStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 36))
                    .foregroundColor(.secondary)
                Text(L10n.tr("preview.selectPrompt"))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private func previewVisual(for item: FolderItem) -> some View {
        if let text = loadedText {
            ScrollView {
                Text(text)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .textSelection(.enabled)
            }
        } else if let pdfThumb = loadedPDFThumbnail {
            Image(nsImage: pdfThumb)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(8)
        } else if let img = loadedImage {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(10)
        } else {
            Image(nsImage: ThumbnailService.shared.cachedOrPlaceholderIcon(for: item.url, isDirectory: item.isDirectory, size: 128))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 96, height: 96)
        }
    }

    private func metadataLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
        }
    }

    private func loadPreviewContent(for item: FolderItem) {
        ThumbnailService.shared.cancel(activeThumbRequest)
        activeThumbRequest = nil
        loadGeneration += 1
        let generation = loadGeneration

        loadedImage = nil
        loadedText = nil
        loadedPDFThumbnail = nil

        let url = item.url
        let ext = url.pathExtension.lowercased()
        let textExts: Set<String> = [
            "txt", "md", "markdown", "swift", "json", "yml", "yaml", "xml",
            "plist", "log", "csv", "sh", "zsh", "py", "js", "ts", "html", "css", "toml", "ini", "conf"
        ]

        if ext == "pdf" {
            DispatchQueue.global(qos: .userInitiated).async {
                let thumb = PDFDocument(url: url)?.page(at: 0)?.thumbnail(of: NSSize(width: 360, height: 240), for: .mediaBox)
                DispatchQueue.main.async {
                    guard self.loadGeneration == generation else { return }
                    self.loadedPDFThumbnail = thumb
                }
            }
            return
        }

        if !item.isDirectory && textExts.contains(ext) && item.fileSize < 512_000 {
            DispatchQueue.global(qos: .userInitiated).async {
                let str: String?
                if let data = try? Data(contentsOf: url) {
                    str = String(data: data.prefix(16_384), encoding: .utf8)
                } else {
                    str = nil
                }
                DispatchQueue.main.async {
                    guard self.loadGeneration == generation else { return }
                    if let str {
                        self.loadedText = str
                    } else {
                        self.activeThumbRequest = ThumbnailService.shared.loadThumbnail(for: url, size: 256) { img in
                            guard self.loadGeneration == generation else { return }
                            self.loadedImage = img
                        }
                    }
                }
            }
            return
        }

        activeThumbRequest = ThumbnailService.shared.loadThumbnail(for: url, size: 256) { img in
            guard self.loadGeneration == generation else { return }
            self.loadedImage = img
        }
    }
}

// MARK: - Context Menu & Quick Settings Popover

private struct ItemContextMenu: View {
    let item: FolderItem
    @ObservedObject var viewModel: FolderPreviewViewModel

    var body: some View {
        Button(L10n.tr("action.open")) {
            viewModel.openItem(item)
        }

        if !item.isExpandableFolder {
            let apps = FileActions.compatibleApplications(for: item.url)
            if !apps.isEmpty {
                Menu(L10n.tr("action.openWith")) {
                    ForEach(apps.prefix(10)) { app in
                        Button(app.name) {
                            FileActions.openFile(item.url, withApplication: app.url)
                        }
                    }
                }
            }
        }

        Divider()

        Button(L10n.tr("action.getInfo")) {
            viewModel.showInfo(for: item)
        }
        Button(L10n.tr("action.finderInfo")) {
            _ = FileActions.openFinderGetInfo(item.url)
        }
        Button(L10n.tr("action.showInFinder")) {
            FileActions.showInFinder([item.url])
        }

        Divider()

        Button(L10n.tr("action.copy")) {
            FileActions.copyItems([item.url])
        }
        Button(L10n.tr("action.copyPath")) {
            FileActions.copyPaths([item.url])
        }

        if item.isExpandableFolder {
            Divider()
            Button(L10n.tr("action.ignoreFolder")) {
                viewModel.ignoreFolder(item)
            }
        }

        Divider()

        Button(L10n.tr("action.moveToTrash"), role: .destructive) {
            viewModel.requestTrash(for: [item])
        }
    }
}

private struct QuickPreviewSettingsPopover: View {
    @ObservedObject var settings: FolderSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.tr("nav.appearance"))
                .font(.headline)

            SegmentedPresetRow(
                title: L10n.tr("appearance.rowHeight"),
                selection: $settings.rowHeightPreset
            )

            SegmentedPresetRow(
                title: L10n.tr("appearance.textSize"),
                selection: $settings.textSizePreset
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.tr("appearance.iconSize"))
                        .font(.subheadline)
                    Spacer()
                    Text("\(Int(settings.iconSize)) pt")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                Slider(value: $settings.iconSize, in: 40...200, step: 4)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Toggle(L10n.tr("behaviors.showHidden"), isOn: $settings.showHiddenFiles)
                Toggle(L10n.tr("behaviors.keepFoldersOnTop"), isOn: $settings.keepFoldersOnTop)
                Toggle(L10n.tr("behaviors.expandAll"), isOn: $settings.expandAllChildFolders)
                Toggle(L10n.tr("appearance.showPathBar"), isOn: $settings.showPathBar)
            }

            Stepper(value: $settings.folderDepth, in: 1...6) {
                Text("\(L10n.tr("behaviors.folderDepth")): \(settings.folderDepth)")
            }
        }
        .padding(14)
        .frame(width: 276)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct SegmentedPresetRow: View {
    let title: String
    @Binding var selection: SizePreset

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Picker("", selection: $selection) {
                ForEach(SizePreset.allCases) { preset in
                    Text(preset.localizedTitle).tag(preset)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
