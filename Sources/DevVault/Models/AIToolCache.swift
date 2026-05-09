import Foundation

/// Sub-category for AI tool cache items
enum AIToolCacheType: String, CaseIterable {
    case modelWeights = "Model Weights"
    case browserRecordings = "Browser Recordings"
    case updaterLeftovers = "Updater Leftovers"
    case orphanedAppData = "Orphaned App Data"
}

/// Represents an AI tool cache entry
final class AIToolCache: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let toolName: String
    let cacheType: AIToolCacheType
    let itemName: String?
    let size: Int64
    let lastAccessed: Date?
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String {
        if let itemName = itemName {
            return "\(toolName) — \(itemName)"
        }
        return toolName
    }

    var explanation: String {
        switch cacheType {
        case .modelWeights:
            let sizeStr = ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
            let name = itemName ?? "model"
            let accessInfo: String
            if let lastAccessed = lastAccessed {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .full
                accessInfo = "last accessed \(formatter.localizedString(for: lastAccessed, relativeTo: Date()))"
            } else {
                accessInfo = "access date unknown"
            }
            return "\(name) weights, \(accessInfo). Will re-download from source if you use it again (~\(sizeStr))."

        case .browserRecordings:
            return "Screenshots and recordings captured automatically during \(toolName) browser sessions. These are temporary logs, not anything you created."

        case .updaterLeftovers:
            return "Old update bundles for \(toolName). The update has already been applied — these are leftovers that can be safely removed."

        case .orphanedAppData:
            return "Application data for \(toolName), but the app is no longer installed in /Applications. Safe to delete if you don't plan to reinstall."
        }
    }

    init(
        path: String,
        toolName: String,
        cacheType: AIToolCacheType,
        itemName: String? = nil,
        size: Int64,
        lastAccessed: Date? = nil,
        status: ItemStatus = .safe
    ) {
        self.path = path
        self.toolName = toolName
        self.cacheType = cacheType
        self.itemName = itemName
        self.size = size
        self.lastAccessed = lastAccessed
        self.status = status
        self.isSelected = status.isPreChecked
    }
}
