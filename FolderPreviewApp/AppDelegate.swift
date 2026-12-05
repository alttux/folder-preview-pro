import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindow: NSWindow?
    private var controller: AppController?
    private var screenshotOutputURL: URL?
    private var initialPreviewFolder: URL?
    private var frameCounter: Int = 0
    private var screenshotTimer: Timer?

    init(screenshotOutputPath: String?, previewFolderPath: String?) {
        if let path = screenshotOutputPath, !path.isEmpty {
            self.screenshotOutputURL = URL(fileURLWithPath: path)
        }
        if let folder = previewFolderPath, !folder.isEmpty {
            self.initialPreviewFolder = URL(fileURLWithPath: folder)
        }
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let startTab: SidebarTab = (initialPreviewFolder != nil || screenshotOutputURL != nil) ? .preview : .home
        let appController = AppController(initialFolderURL: initialPreviewFolder, initialTab: startTab)
        self.controller = appController

        let windowSize = NSSize(width: 960, height: 580)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: windowSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("app.title")
        window.center()

        let hosting = NSHostingView(rootView: MainWindowView(controller: appController))
        window.contentView = hosting
        self.mainWindow = window

        setupMenuBar()

        if let outputURL = screenshotOutputURL {
            // Open without taking focus so automated checks never interrupt the user.
            NSApp.setActivationPolicy(.accessory)
            window.orderFront(nil)
            window.layoutIfNeeded()
            hosting.layoutSubtreeIfNeeded()
            startScreenshotRenderLoop(outputURL: outputURL)
        } else {
            NSApp.setActivationPolicy(.regular)
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let folderURL = urls.first else { return }
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: folderURL.path, isDirectory: &isDir), isDir.boolValue {
            controller?.openFolder(folderURL)
            mainWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func startScreenshotRenderLoop(outputURL: URL) {
        frameCounter = 0
        screenshotTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            guard let self, let window = self.mainWindow, let view = window.contentView else {
                timer.invalidate()
                NSApp.terminate(nil)
                return
            }
            self.frameCounter += 1
            view.needsDisplay = true
            view.layoutSubtreeIfNeeded()

            if self.frameCounter >= 120 {
                timer.invalidate()
                self.captureWindow(view: view, to: outputURL)
                NSApp.terminate(nil)
            }
        }
        if let timer = screenshotTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func captureWindow(view: NSView, to outputURL: URL) {
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        guard let pngData = rep.representation(using: .png, properties: [:]) else { return }

        let parent = outputURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try? pngData.write(to: outputURL)
    }

    private func setupMenuBar() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.tr("home.previewFolder"), action: #selector(openFolderMenuAction), keyEquivalent: "o")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit \(L10n.tr("app.title"))", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        NSApp.mainMenu = mainMenu
    }

    @objc private func openFolderMenuAction() {
        controller?.chooseFolder()
    }
}
