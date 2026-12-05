import AppKit
import QuickLookThumbnailing

final class ThumbnailService {
    static let shared = ThumbnailService()

    private let cache = NSCache<NSString, NSImage>()
    private let queue = DispatchQueue(label: "com.folderpreview.thumbnails", qos: .userInitiated)

    private init() {
        cache.countLimit = 400
    }

    func cachedOrSystemIcon(for url: URL, size: CGFloat) -> NSImage {
        let key = cacheKey(for: url, size: size)
        if let cached = cache.object(forKey: key) {
            return cached
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: size, height: size)
        return icon
    }

    func loadThumbnail(for url: URL, size: CGFloat, scale: CGFloat = 2.0, completion: @escaping (NSImage) -> Void) {
        let roundedSize = max(16, ceil(size / 8.0) * 8.0)
        let key = cacheKey(for: url, size: roundedSize)
        if let cached = cache.object(forKey: key) {
            completion(cached)
            return
        }

        let targetSize = CGSize(width: roundedSize, height: roundedSize)
        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: targetSize,
            scale: scale,
            representationTypes: [.icon, .thumbnail]
        )

        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] representation, _ in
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
    }

    func clearCache() {
        cache.removeAllObjects()
    }

    private func cacheKey(for url: URL, size: CGFloat) -> NSString {
        "\(url.path)|\(Int(size))" as NSString
    }
}
