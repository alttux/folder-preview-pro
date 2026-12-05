import Foundation
import ImageIO
import UniformTypeIdentifiers

struct FolderItem: Identifiable, Hashable {
    let id: URL
    let url: URL
    let name: String
    let isDirectory: Bool
    let isPackage: Bool
    let isHidden: Bool
    let fileSize: Int64
    let dateModified: Date?
    let dateCreated: Date?
    let dateLastOpened: Date?
    let dateAdded: Date?
    let kind: String
    let typeIdentifier: String?
    let dimensions: String?
    let formattedSize: String
    let formattedModifiedDate: String
    var children: [FolderItem]?
    var depth: Int

    private static let modifiedDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f
    }()

    init(
        id: URL,
        url: URL,
        name: String,
        isDirectory: Bool,
        isPackage: Bool,
        isHidden: Bool,
        fileSize: Int64,
        dateModified: Date?,
        dateCreated: Date?,
        dateLastOpened: Date?,
        dateAdded: Date?,
        kind: String,
        typeIdentifier: String?,
        dimensions: String?,
        children: [FolderItem]? = nil,
        depth: Int
    ) {
        self.id = id
        self.url = url
        self.name = name
        self.isDirectory = isDirectory
        self.isPackage = isPackage
        self.isHidden = isHidden
        self.fileSize = fileSize
        self.dateModified = dateModified
        self.dateCreated = dateCreated
        self.dateLastOpened = dateLastOpened
        self.dateAdded = dateAdded
        self.kind = kind
        self.typeIdentifier = typeIdentifier
        self.dimensions = dimensions
        let expandableFolder = isDirectory && !isPackage
        self.formattedSize = expandableFolder
            ? "—"
            : ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
        self.formattedModifiedDate = dateModified.map { Self.modifiedDateFormatter.string(from: $0) } ?? "—"
        self.children = children
        self.depth = depth
    }

    var isExpandableFolder: Bool {
        isDirectory && !isPackage
    }

    static func == (lhs: FolderItem, rhs: FolderItem) -> Bool {
        lhs.url == rhs.url &&
        lhs.dateModified == rhs.dateModified &&
        lhs.fileSize == rhs.fileSize &&
        lhs.children?.count == rhs.children?.count
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }
}

enum FolderScanner {
    private static let resourceKeys: Set<URLResourceKey> = [
        .nameKey,
        .localizedNameKey,
        .isDirectoryKey,
        .isPackageKey,
        .isHiddenKey,
        .fileSizeKey,
        .totalFileSizeKey,
        .contentModificationDateKey,
        .creationDateKey,
        .contentAccessDateKey,
        .addedToDirectoryDateKey,
        .localizedTypeDescriptionKey,
        .typeIdentifierKey
    ]

    static func scan(
        folderURL: URL,
        showHidden: Bool,
        keepFoldersOnTop: Bool,
        sortOption: SortOption,
        ascending: Bool,
        maxDepth: Int,
        expandAll: Bool,
        ignoredFolders: Set<String>
    ) -> (items: [FolderItem], totalFiles: Int, totalFolders: Int, totalBytes: Int64) {
        var totalFiles = 0
        var totalFolders = 0
        var totalBytes: Int64 = 0

        func scanLevel(url: URL, currentDepth: Int) -> [FolderItem] {
            let options: FileManager.DirectoryEnumerationOptions = showHidden ? [] : [.skipsHiddenFiles]
            guard let urls = try? FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: Array(resourceKeys),
                options: options
            ) else {
                return []
            }

            var levelItems: [FolderItem] = []
            levelItems.reserveCapacity(urls.count)

            for childURL in urls {
                let values = try? childURL.resourceValues(forKeys: resourceKeys)
                let name = values?.localizedName ?? values?.name ?? childURL.lastPathComponent
                let isDir = values?.isDirectory ?? false
                let isPkg = values?.isPackage ?? false
                let isHidden = values?.isHidden ?? childURL.lastPathComponent.hasPrefix(".")
                let size = Int64(values?.totalFileSize ?? values?.fileSize ?? 0)
                let modDate = values?.contentModificationDate
                let createDate = values?.creationDate
                let openDate = values?.contentAccessDate
                let addDate = values?.addedToDirectoryDate
                let kind = values?.localizedTypeDescription ?? (isDir ? "Folder" : "Document")
                let uti = values?.typeIdentifier
                let dimensions = readImageDimensionsIfApplicable(url: childURL, uti: uti, isDir: isDir)

                if currentDepth == 0 {
                    if isDir && !isPkg {
                        totalFolders += 1
                    } else {
                        totalFiles += 1
                        totalBytes += size
                    }
                }

                var subChildren: [FolderItem]? = nil
                let isFolder = isDir && !isPkg
                if isFolder && expandAll && currentDepth + 1 < maxDepth && !ignoredFolders.contains(childURL.lastPathComponent) {
                    let nested = scanLevel(url: childURL, currentDepth: currentDepth + 1)
                    subChildren = nested.isEmpty ? nil : nested
                }

                let item = FolderItem(
                    id: childURL,
                    url: childURL,
                    name: name,
                    isDirectory: isDir,
                    isPackage: isPkg,
                    isHidden: isHidden,
                    fileSize: size,
                    dateModified: modDate,
                    dateCreated: createDate,
                    dateLastOpened: openDate,
                    dateAdded: addDate,
                    kind: kind,
                    typeIdentifier: uti,
                    dimensions: dimensions,
                    children: subChildren,
                    depth: currentDepth
                )
                levelItems.append(item)
            }

            return sort(items: levelItems, keepFoldersOnTop: keepFoldersOnTop, sortOption: sortOption, ascending: ascending)
        }

        let rootItems = scanLevel(url: folderURL, currentDepth: 0)
        return (rootItems, totalFiles, totalFolders, totalBytes)
    }

    static func scanImmediateChildren(
        of folderURL: URL,
        depth: Int,
        showHidden: Bool,
        keepFoldersOnTop: Bool,
        sortOption: SortOption,
        ascending: Bool
    ) -> [FolderItem] {
        let options: FileManager.DirectoryEnumerationOptions = showHidden ? [] : [.skipsHiddenFiles]
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: Array(resourceKeys),
            options: options
        ) else {
            return []
        }

        let items: [FolderItem] = urls.map { childURL in
            let values = try? childURL.resourceValues(forKeys: resourceKeys)
            let name = values?.localizedName ?? values?.name ?? childURL.lastPathComponent
            let isDir = values?.isDirectory ?? false
            let isPkg = values?.isPackage ?? false
            let isHidden = values?.isHidden ?? childURL.lastPathComponent.hasPrefix(".")
            let size = Int64(values?.totalFileSize ?? values?.fileSize ?? 0)
            let uti = values?.typeIdentifier
            return FolderItem(
                id: childURL,
                url: childURL,
                name: name,
                isDirectory: isDir,
                isPackage: isPkg,
                isHidden: isHidden,
                fileSize: size,
                dateModified: values?.contentModificationDate,
                dateCreated: values?.creationDate,
                dateLastOpened: values?.contentAccessDate,
                dateAdded: values?.addedToDirectoryDate,
                kind: values?.localizedTypeDescription ?? (isDir ? "Folder" : "Document"),
                typeIdentifier: uti,
                dimensions: readImageDimensionsIfApplicable(url: childURL, uti: uti, isDir: isDir),
                children: nil,
                depth: depth
            )
        }

        return sort(items: items, keepFoldersOnTop: keepFoldersOnTop, sortOption: sortOption, ascending: ascending)
    }

    static func sort(
        items: [FolderItem],
        keepFoldersOnTop: Bool,
        sortOption: SortOption,
        ascending: Bool
    ) -> [FolderItem] {
        items.sorted { lhs, rhs in
            if keepFoldersOnTop && lhs.isExpandableFolder != rhs.isExpandableFolder {
                return lhs.isExpandableFolder
            }

            let comparison: ComparisonResult
            switch sortOption {
            case .name:
                comparison = lhs.name.localizedStandardCompare(rhs.name)
            case .dateModified:
                comparison = compareDates(lhs.dateModified, rhs.dateModified)
            case .dateCreated:
                comparison = compareDates(lhs.dateCreated, rhs.dateCreated)
            case .dateLastOpened:
                comparison = compareDates(lhs.dateLastOpened, rhs.dateLastOpened)
            case .dateAdded:
                comparison = compareDates(lhs.dateAdded, rhs.dateAdded)
            case .size:
                if lhs.fileSize == rhs.fileSize {
                    comparison = lhs.name.localizedStandardCompare(rhs.name)
                } else {
                    comparison = lhs.fileSize < rhs.fileSize ? .orderedAscending : .orderedDescending
                }
            case .kind:
                let kindCmp = lhs.kind.localizedStandardCompare(rhs.kind)
                comparison = kindCmp == .orderedSame ? lhs.name.localizedStandardCompare(rhs.name) : kindCmp
            }

            if comparison == .orderedSame {
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
            return ascending ? (comparison == .orderedAscending) : (comparison == .orderedDescending)
        }
    }

    private static func compareDates(_ a: Date?, _ b: Date?) -> ComparisonResult {
        switch (a, b) {
        case let (d1?, d2?): return d1.compare(d2)
        case (_?, nil): return .orderedDescending
        case (nil, _?): return .orderedAscending
        case (nil, nil): return .orderedSame
        }
    }

    private static func readImageDimensionsIfApplicable(url: URL, uti: String?, isDir: Bool) -> String? {
        guard !isDir else { return nil }
        if let uti, let type = UTType(uti), !type.conforms(to: .image) {
            return nil
        }
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "heic", "tiff", "tif", "bmp", "svg"]
        if uti == nil && !imageExts.contains(ext) {
            return nil
        }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int else {
            return nil
        }
        return "\(w) × \(h)"
    }
}
