import AppKit
import SwiftUI

struct FileDetailsMetadata {
    let url: URL
    let name: String
    let kind: String
    let isDirectory: Bool
    let isPackage: Bool
    let fileSize: Int64
    let folderChildCount: Int?
    let created: Date?
    let modified: Date?
    let lastOpened: Date?
    let dimensions: String?
    let permissionsString: String

    static func load(for item: FolderItem) -> FileDetailsMetadata {
        let fm = FileManager.default
        let attrs = try? fm.attributesOfItem(atPath: item.url.path)
        let posix = (attrs?[.posixPermissions] as? NSNumber)?.intValue ?? 0
        let permString = Self.formatPosixPermissions(posix)

        var childCount: Int? = nil
        if item.isExpandableFolder {
            childCount = (try? fm.contentsOfDirectory(atPath: item.url.path).count)
        }

        return FileDetailsMetadata(
            url: item.url,
            name: item.name,
            kind: item.kind,
            isDirectory: item.isDirectory,
            isPackage: item.isPackage,
            fileSize: item.fileSize,
            folderChildCount: childCount,
            created: item.dateCreated,
            modified: item.dateModified,
            lastOpened: item.dateLastOpened,
            dimensions: item.dimensions,
            permissionsString: permString
        )
    }

    private static func formatPosixPermissions(_ mode: Int) -> String {
        let triples = [
            (mode >> 6) & 0b111,
            (mode >> 3) & 0b111,
            mode & 0b111
        ]
        let perms = triples.map { bits -> String in
            let r = (bits & 4) != 0 ? "r" : "-"
            let w = (bits & 2) != 0 ? "w" : "-"
            let x = (bits & 1) != 0 ? "x" : "-"
            return r + w + x
        }.joined()
        return String(format: "%@ (0%o)", perms, mode)
    }
}

struct FileInfoSheetView: View {
    let item: FolderItem
    let onOpen: () -> Void
    let onShowInFinder: () -> Void
    let onMoveToTrash: () -> Void
    let onClose: () -> Void

    @State private var thumbnail: NSImage?
    @State private var metadata: FileDetailsMetadata?

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        let info = metadata ?? FileDetailsMetadata.load(for: item)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(nsImage: thumbnail ?? ThumbnailService.shared.cachedOrSystemIcon(for: item.url, size: 64))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 56, height: 56)
                    .cornerRadius(8)

                VStack(alignment: .leading, spacing: 4) {
                    Text(info.name)
                        .font(.headline)
                        .lineLimit(2)
                        .textSelection(.enabled)
                    Text(info.kind)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }

            Divider()

            GridLikeInfoRows(info: info, formatter: Self.dateFormatter)

            Divider()

            HStack(spacing: 8) {
                Button(L10n.tr("action.open"), action: onOpen)
                Button(L10n.tr("action.showInFinder"), action: onShowInFinder)
                Button(L10n.tr("action.finderInfo")) {
                    _ = FileActions.openFinderGetInfo(item.url)
                }
                Spacer()
                Button(role: .destructive) {
                    onMoveToTrash()
                } label: {
                    Text(L10n.tr("action.moveToTrash"))
                }
                Button(L10n.tr("info.close"), action: onClose)
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(18)
        .frame(width: 480)
        .onAppear {
            metadata = FileDetailsMetadata.load(for: item)
            ThumbnailService.shared.loadThumbnail(for: item.url, size: 128) { img in
                self.thumbnail = img
            }
        }
    }
}

private struct GridLikeInfoRows: View {
    let info: FileDetailsMetadata
    let formatter: DateFormatter

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            InfoRow(label: L10n.tr("info.kind"), value: info.kind)
            if let count = info.folderChildCount {
                InfoRow(label: L10n.tr("info.contents"), value: "\(count) \(L10n.tr("preview.itemsCount"))")
            } else {
                let exactBytes = NumberFormatter.localizedString(from: NSNumber(value: info.fileSize), number: .decimal)
                let formatted = ByteCountFormatter.string(fromByteCount: info.fileSize, countStyle: .file)
                InfoRow(label: L10n.tr("info.size"), value: "\(formatted) (\(exactBytes) B)")
            }
            if let dims = info.dimensions {
                InfoRow(label: L10n.tr("info.dimensions"), value: dims)
            }
            InfoRow(label: L10n.tr("info.location"), value: info.url.deletingLastPathComponent().path)
            if let created = info.created {
                InfoRow(label: L10n.tr("info.created"), value: formatter.string(from: created))
            }
            if let modified = info.modified {
                InfoRow(label: L10n.tr("info.modified"), value: formatter.string(from: modified))
            }
            if let lastOpened = info.lastOpened {
                InfoRow(label: L10n.tr("info.lastOpened"), value: formatter.string(from: lastOpened))
            }
            InfoRow(label: L10n.tr("info.permissions"), value: info.permissionsString)
        }
    }
}

private struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.callout)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .trailing)
            Text(value)
                .font(.callout)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
