import AppKit
import QuickLookThumbnailing
import UniformTypeIdentifiers

final class ThumbnailService {
    static let shared = ThumbnailService()

    private let cache = NSCache<NSString, NSImage>()
    private let queue = DispatchQueue(label: "com.folderpreview.thumbnails", qos: .userInitiated)
    private lazy var defaultFolderIcon: NSImage = NSWorkspace.shared.icon(for: .folder)
    private lazy var defaultFileIcon: NSImage = NSWorkspace.shared.icon(for: .data)

    private init() {
        cache.countLimit = 600
    }

    func normalizedSize(_ size: CGFloat) -> CGFloat {
        max(16, ceil(size / 8.0) * 8.0)
    }

    func cachedOrPlaceholderIcon(for url: URL, isDirectory: Bool, size: CGFloat) -> NSImage {
        let rounded = normalizedSize(size)
        let key = cacheKey(for: url, size: rounded)
        if let cached = cache.object(forKey: key) {
            return cached
        }
        return isDirectory ? defaultFolderIcon : defaultFileIcon
    }

    func cachedOrSystemIcon(for url: URL, size: CGFloat) -> NSImage {
        let rounded = normalizedSize(size)
        let key = cacheKey(for: url, size: rounded)
        if let cached = cache.object(forKey: key) {
            return cached
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: rounded, height: rounded)
        cache.setObject(icon, forKey: key)
        return icon
    }

    @discardableResult
    func loadThumbnail(
        for url: URL,
        size: CGFloat,
        scale: CGFloat = 2.0,
        completion: @escaping (NSImage) -> Void
    ) -> QLThumbnailGenerator.Request? {
        let roundedSize = normalizedSize(size)
        let key = cacheKey(for: url, size: roundedSize)
        if let cached = cache.object(forKey: key) {
            completion(cached)
            return nil
        }

        let targetSize = CGSize(width: roundedSize, height: roundedSize)
        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: targetSize,
            scale: scale,
            representationTypes: [.icon, .thumbnail]
        )

        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] representation, error in
            if let qlErr = error as? QLThumbnailError, qlErr.code == .requestCancelled {
                return
            }
            if let rep = representation {
                let image = rep.nsImage
                self?.cache.setObject(image, forKey: key)
                DispatchQueue.main.async {
                    completion(image)
                }
            } else {
                self?.queue.async {
                    let fallback = NSWorkspace.shared.icon(forFile: url.path)
                    fallback.size = NSSize(width: roundedSize, height: roundedSize)
                    self?.cache.setObject(fallback, forKey: key)
                    DispatchQueue.main.async {
                        completion(fallback)
                    }
                }
            }
        }
        return request
    }

    func cancel(_ request: QLThumbnailGenerator.Request?) {
        guard let request else { return }
        QLThumbnailGenerator.shared.cancel(request)
    }

    func clearCache() {
        cache.removeAllObjects()
    }

    private func cacheKey(for url: URL, size: CGFloat) -> NSString {
        "\(url.path)|\(Int(size))" as NSString
    }
}
