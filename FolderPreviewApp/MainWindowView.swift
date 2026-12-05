import AppKit
import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case home
    case preview
    case appearance
    case behaviors
    case ignoreFolders
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return L10n.tr("nav.home")
        case .preview: return L10n.tr("nav.preview")
        case .appearance: return L10n.tr("nav.appearance")
        case .behaviors: return L10n.tr("nav.behaviors")
        case .ignoreFolders: return L10n.tr("nav.ignoreFolders")
        case .about: return L10n.tr("nav.about")
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .preview: return "folder.badge.gearshape"
        case .appearance: return "paintbrush"
        case .behaviors: return "slider.horizontal.3"
        case .ignoreFolders: return "folder.badge.minus"
        case .about: return "info.circle"
        }
    }
}

final class AppController: ObservableObject {
    @Published var selectedTab: SidebarTab = .home
    @Published var previewFolderURL: URL
    @Published var extensionStatusText: String = L10n.tr("home.statusUnknown")
    @Published var isExtensionEnabled: Bool = false
    @Published var previewViewModel: FolderPreviewViewModel

    init(initialFolderURL: URL? = nil, initialTab: SidebarTab = .home) {
        let fallback = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
        let startURL = initialFolderURL ?? (FileManager.default.isReadableFile(atPath: fallback.path) ? fallback : FileManager.default.homeDirectoryForCurrentUser)
        self.previewFolderURL = startURL
        self.selectedTab = initialTab
        self.previewViewModel = FolderPreviewViewModel(folderURL: startURL, settings: .shared)
        registerAndCheckExtension()
    }

    func openFolder(_ url: URL) {
        previewFolderURL = url
        previewViewModel.rootURL = url
        previewViewModel.load(url: url, pushHistory: false)
        selectedTab = .preview
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.tr("action.open")
        if panel.runModal() == .OK, let url = panel.url {
            openFolder(url)
        }
    }

    func openExtensionsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences") {
            NSWorkspace.shared.open(url)
        } else if let fallback = URL(string: "x-apple.systempreferences:com.apple.preferences.extensions") {
            NSWorkspace.shared.open(fallback)
        }
    }

    func registerAndCheckExtension() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            if let pluginsURL = Bundle.main.builtInPlugInsURL {
                let appexURL = pluginsURL.appendingPathComponent("FolderPreviewExtension.appex")
                if FileManager.default.fileExists(atPath: appexURL.path) {
                    let reg = Process()
                    reg.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
                    reg.arguments = ["-a", appexURL.path]
                    try? reg.run()
                    reg.waitUntilExit()
                }
            }
            self?.checkExtensionStatusSync()
        }
    }

    func checkExtensionStatus() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            self?.checkExtensionStatusSync()
        }
    }

    private func checkExtensionStatusSync() {
        let extID = (Bundle.main.bundleIdentifier ?? "com.folderpreview.app") + ".Extension"
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        proc.arguments = ["-m", "-v", "-i", extID]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        try? proc.run()
        proc.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""
        let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)

        let enabled = trimmed.hasPrefix("+")
        let registered = !trimmed.isEmpty

        DispatchQueue.main.async {
            self.isExtensionEnabled = enabled
            if enabled {
                self.extensionStatusText = L10n.tr("home.statusEnabled")
            } else if registered {
                self.extensionStatusText = L10n.tr("home.statusRegistered")
            } else {
                self.extensionStatusText = L10n.tr("home.statusRegistered")
            }
        }
    }
}

private enum AppIconLoader {
    static func load() -> NSImage {
        #if SWIFT_PACKAGE
        if let url = Bundle.module.url(forResource: "AppIcon", withExtension: "icns"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        #endif
        return Bundle.main.image(forResource: "AppIcon") ?? NSApp.applicationIconImage ?? NSImage()
    }
}

struct MainWindowView: View {
    @ObservedObject var controller: AppController
    @ObservedObject var settings: FolderSettings = .shared

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 205)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.65))

            Divider()

            detailView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 780, minHeight: 520)
    }

    private var appIcon: NSImage {
        AppIconLoader.load()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 32, height: 32)
                    .cornerRadius(7)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n.tr("app.title"))
                        .font(.headline)
                    Text("v1.0")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ForEach(SidebarTab.allCases) { tab in
                Button {
                    controller.selectedTab = tab
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: tab.systemImage)
                            .frame(width: 18)
                            .foregroundColor(controller.selectedTab == tab ? .white : .accentColor)
                        Text(tab.title)
                            .font(.system(size: 13, weight: controller.selectedTab == tab ? .semibold : .regular))
                            .foregroundColor(controller.selectedTab == tab ? .white : .primary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(controller.selectedTab == tab ? Color.accentColor : Color.clear)
                    .cornerRadius(7)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
            }

            Spacer()

            Divider().padding(.horizontal, 10)

            Button {
                controller.chooseFolder()
            } label: {
                Label(L10n.tr("home.previewFolder"), systemImage: "folder.badge.plus")
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 6)
            .padding(.bottom, 10)
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch controller.selectedTab {
        case .home:
            HomePaneView(controller: controller)
        case .preview:
            FolderPreviewView(
                viewModel: controller.previewViewModel,
                onChooseFolder: { controller.chooseFolder() }
            )
        case .appearance:
            AppearanceSettingsView(settings: settings)
        case .behaviors:
            BehaviorsSettingsView(settings: settings)
        case .ignoreFolders:
            IgnoreFoldersSettingsView(settings: settings)
        case .about:
            AboutPaneView()
        }
    }
}

// MARK: - Home Pane

private struct HomePaneView: View {
    @ObservedObject var controller: AppController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 16) {
                    Image(nsImage: AppIconLoader.load())
                        .resizable()
                        .frame(width: 64, height: 64)
                        .cornerRadius(14)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.tr("app.title"))
                            .font(.title.bold())
                        Text(L10n.tr("app.subtitle"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: controller.isExtensionEnabled ? "checkmark.seal.fill" : "puzzlepiece.extension")
                                .foregroundColor(controller.isExtensionEnabled ? .green : .accentColor)
                            Text(L10n.tr("home.enableTitle"))
                                .font(.headline)
                            Spacer()
                            Text(controller.extensionStatusText)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background((controller.isExtensionEnabled ? Color.green : Color.orange).opacity(0.15))
                                .foregroundColor(controller.isExtensionEnabled ? .green : .orange)
                                .cornerRadius(6)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            StepRow(number: "1", text: L10n.tr("home.step1"))
                            StepRow(number: "2", text: L10n.tr("home.step2"))
                            StepRow(number: "3", text: L10n.tr("home.step3"))
                            StepRow(number: "4", text: L10n.tr("home.step4"))
                        }

                        HStack(spacing: 10) {
                            Button(L10n.tr("home.openSettings")) {
                                controller.openExtensionsSettings()
                            }
                            .buttonStyle(.borderedProminent)

                            Button(L10n.tr("home.registerExt")) {
                                controller.registerAndCheckExtension()
                            }
                            .buttonStyle(.bordered)

                            Button(L10n.tr("home.refreshStatus")) {
                                controller.checkExtensionStatus()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(6)
                }

                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.tr("nav.preview"))
                            .font(.headline)
                        Text(L10n.tr("home.testHint"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        HStack(spacing: 10) {
                            Button(L10n.tr("home.previewFolder")) {
                                controller.chooseFolder()
                            }
                            .buttonStyle(.borderedProminent)

                            Button(L10n.tr("nav.preview")) {
                                controller.selectedTab = .preview
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                }
            }
            .padding(24)
        }
    }
}

private struct StepRow: View {
    let number: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.bold())
                .frame(width: 20, height: 20)
                .background(Color.accentColor.opacity(0.15))
                .foregroundColor(.accentColor)
                .clipShape(Circle())
            Text(text)
                .font(.callout)
        }
    }
}

// MARK: - Appearance Settings

private struct AppearanceSettingsView: View {
    @ObservedObject var settings: FolderSettings

    var body: some View {
        Form {
            Section(L10n.tr("nav.appearance")) {
                Picker(L10n.tr("appearance.defaultView"), selection: $settings.viewStyle) {
                    ForEach(ViewStyle.allCases) { style in
                        Label(style.localizedTitle, systemImage: style.systemImage).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L10n.tr("appearance.iconSize"))
                        Spacer()
                        Text("\(Int(settings.iconSize)) pt")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $settings.iconSize, in: 40...200, step: 4)
                }

                Picker(L10n.tr("appearance.rowHeight"), selection: $settings.rowHeightPreset) {
                    ForEach(SizePreset.allCases) { preset in
                        Text(preset.localizedTitle).tag(preset)
                    }
                }
                .pickerStyle(.segmented)

                Picker(L10n.tr("appearance.textSize"), selection: $settings.textSizePreset) {
                    ForEach(SizePreset.allCases) { preset in
                        Text(preset.localizedTitle).tag(preset)
                    }
                }
                .pickerStyle(.segmented)

                Picker(L10n.tr("appearance.windowSize"), selection: $settings.windowSizePreset) {
                    ForEach(WindowSizePreset.allCases) { preset in
                        Text(preset.localizedTitle).tag(preset)
                    }
                }

                Toggle(L10n.tr("appearance.showToolbar"), isOn: $settings.showToolbar)
                Toggle(L10n.tr("appearance.showPathBar"), isOn: $settings.showPathBar)
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

// MARK: - Behaviors Settings

private struct BehaviorsSettingsView: View {
    @ObservedObject var settings: FolderSettings

    var body: some View {
        Form {
            Section(L10n.tr("nav.behaviors")) {
                Toggle(L10n.tr("behaviors.showHidden"), isOn: $settings.showHiddenFiles)
                Toggle(L10n.tr("behaviors.keepFoldersOnTop"), isOn: $settings.keepFoldersOnTop)
                Toggle(L10n.tr("behaviors.expandAll"), isOn: $settings.expandAllChildFolders)
                Toggle(L10n.tr("behaviors.doubleClickOpen"), isOn: $settings.doubleClickToOpen)

                Stepper(value: $settings.folderDepth, in: 1...8) {
                    HStack {
                        Text(L10n.tr("behaviors.folderDepth"))
                        Spacer()
                        Text("\(settings.folderDepth) \(L10n.tr("behaviors.depthLevel"))")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

// MARK: - Ignore Folders

private struct IgnoreFoldersSettingsView: View {
    @ObservedObject var settings: FolderSettings
    @State private var newFolderName: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.tr("nav.ignoreFolders"))
                .font(.title2.bold())
            Text(L10n.tr("ignore.description"))
                .foregroundColor(.secondary)

            HStack {
                TextField(L10n.tr("ignore.placeholder"), text: $newFolderName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        addFolder()
                    }
                Button(L10n.tr("ignore.add")) {
                    addFolder()
                }
                .disabled(newFolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            List {
                ForEach(settings.ignoredFolders, id: \.self) { name in
                    HStack {
                        Image(systemName: "folder.badge.minus")
                            .foregroundColor(.secondary)
                        Text(name)
                        Spacer()
                        Button(role: .destructive) {
                            settings.removeIgnoredFolder(name)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            .cornerRadius(8)
        }
        .padding(24)
    }

    private func addFolder() {
        settings.addIgnoredFolder(newFolderName)
        newFolderName = ""
    }
}

// MARK: - About

private struct AboutPaneView: View {
    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(nsImage: AppIconLoader.load())
                .resizable()
                .frame(width: 84, height: 84)
                .cornerRadius(18)

            Text(L10n.tr("app.title"))
                .font(.title.bold())

            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
            Text("Version \(version) (\(build))")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text(L10n.tr("about.description"))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(24)
    }
}
