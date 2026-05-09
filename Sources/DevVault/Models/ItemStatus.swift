import Foundation

/// Status classification for scanned items
enum ItemStatus: String, CaseIterable, Identifiable, Codable {
    case active = "Active"
    case stale = "Stale"
    case orphaned = "Orphaned"
    case noManifest = "No Manifest"
    case safe = "Safe to Clear"
    case warning = "Warning"
    case system = "System"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var explanation: String {
        switch self {
        case .active:
            return "This item belongs to an active project with recent activity."
        case .stale:
            return "This item hasn't been used in over 60 days. Likely safe to remove."
        case .orphaned:
            return "The parent project is gone or empty. Safe to delete."
        case .noManifest:
            return "No manifest file found to recreate this. Delete with caution."
        case .safe:
            return "Safe to clear. Will be re-downloaded or regenerated when needed."
        case .warning:
            return "Deleting this may have side effects. Read the explanation carefully."
        case .system:
            return "System-managed. Do not delete."
        }
    }

    var sortOrder: Int {
        switch self {
        case .orphaned: return 0
        case .stale: return 1
        case .noManifest: return 2
        case .safe: return 3
        case .warning: return 4
        case .active: return 5
        case .system: return 6
        }
    }

    /// Whether this item should be pre-checked for deletion
    var isPreChecked: Bool {
        switch self {
        case .orphaned, .stale: return true
        default: return false
        }
    }

    /// Whether the user can interact with this item
    var isSelectable: Bool {
        self != .system
    }
}
