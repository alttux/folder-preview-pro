import Cocoa
import Quartz
import SwiftUI

final class PreviewViewController: NSViewController, QLPreviewingController {
    private var hostingView: NSHostingView<FolderPreviewView>?
    private var viewModel: FolderPreviewViewModel?
    private var securityScopedURL: URL?

    override func loadView() {
        let container = NSView(frame: NSRect(origin: .zero, size: FolderSettings.shared.windowSizePreset.cgSize))
        self.view = container
    }

    deinit {
        securityScopedURL?.stopAccessingSecurityScopedResource()
    }

    func preparePreviewOfFile(at url: URL, completionHandler handler: @escaping (Error?) -> Void) {
        FolderSettings.shared.reloadFromDisk()
        let didAccess = url.startAccessingSecurityScopedResource()
        if didAccess {
            securityScopedURL = url
        }

        DispatchQueue.main.async { [weak self] in
            guard let self else {
                handler(nil)
                return
            }

            self.preferredContentSize = FolderSettings.shared.windowSizePreset.cgSize

            let vm = FolderPreviewViewModel(folderURL: url, settings: .shared)
            self.viewModel = vm

            let rootView = FolderPreviewView(viewModel: vm)
            let hosting = NSHostingView(rootView: rootView)
            hosting.translatesAutoresizingMaskIntoConstraints = false

            self.view.subviews.forEach { $0.removeFromSuperview() }
            self.view.addSubview(hosting)

            NSLayoutConstraint.activate([
                hosting.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
                hosting.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
                hosting.topAnchor.constraint(equalTo: self.view.topAnchor),
                hosting.bottomAnchor.constraint(equalTo: self.view.bottomAnchor)
            ])

            self.hostingView = hosting
            handler(nil)
        }
    }
}
