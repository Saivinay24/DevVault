import Foundation

/// Represents a VS Code or Cursor extension with version info
final class ExtensionEntry: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let publisher: String
    let extensionName: String
    let version: String
    let size: Int64
    let isLatest: Bool
    let editorName: String  // "VS Code" or "Cursor"
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String {
        "\(publisher).\(extensionName)"
    }

    var fullDisplayName: String {
        "\(publisher).\(extensionName)-\(version)"
    }

    var explanation: String {
        if isLatest {
            return "Current version of \(displayName) for \(editorName). Do not delete — this is your active extension."
        } else {
            return "Outdated version \(version) of \(displayName). The newer version is already installed. Safe to remove."
        }
    }

    init(
        path: String,
        publisher: String,
        extensionName: String,
        version: String,
        size: Int64,
        isLatest: Bool,
        editorName: String
    ) {
        self.path = path
        self.publisher = publisher
        self.extensionName = extensionName
        self.version = version
        self.size = size
        self.isLatest = isLatest
        self.editorName = editorName
        self.status = isLatest ? .active : .stale
        self.isSelected = !isLatest
    }
}
