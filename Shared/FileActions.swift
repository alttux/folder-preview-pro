import AppKit
import Foundation

enum FileActions {
    struct AppCandidate: Identifiable {
        let id: URL
        let name: String
        let url: URL
        let icon: NSImage
    }

    static func openFile(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    static func openFile(_ url: URL, withApplication appURL: URL) {
        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: config, completionHandler: nil)
    }

    static func compatibleApplications(for url: URL) -> [AppCandidate] {
        let appURLs = NSWorkspace.shared.urlsForApplications(toOpen: url)
        return appURLs.map { appURL in
            let name = FileManager.default.displayName(atPath: appURL.path)
                .replacingOccurrences(of: ".app", with: "")
            let icon = NSWorkspace.shared.icon(forFile: appURL.path)
            icon.size = NSSize(width: 16, height: 16)
            return AppCandidate(id: appURL, name: name, url: appURL, icon: icon)
        }
    }

    static func showInFinder(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting(urls)
    }

    @discardableResult
    static func openFinderGetInfo(_ url: URL) -> Bool {
        let escapedPath = url.path
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = """
        tell application "Finder"
            activate
            open information window of (POSIX file "\(escapedPath)" as alias)
        end tell
        """
        if let script = NSAppleScript(source: source) {
            var errorDict: NSDictionary?
            script.executeAndReturnError(&errorDict)
            if errorDict == nil {
                return true
            }
        }
        return false
    }

    static func moveToTrash(_ urls: [URL]) throws {
        for url in urls {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        }
    }

    static func copyItems(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects(urls as [NSURL])
    }

    static func copyPaths(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        let paths = urls.map(\.path).joined(separator: "\n")
        pasteboard.setString(paths, forType: .string)
    }
}
