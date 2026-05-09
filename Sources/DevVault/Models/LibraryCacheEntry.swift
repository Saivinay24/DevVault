import Foundation

/// Safety classification for library cache items
enum LibraryCacheSafety: String {
    case safeToDelete = "Safe to Clear"
    case appData = "App Data"
    case system = "System"
}

/// Represents an entry in ~/Library/Caches
final class LibraryCacheEntry: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let folderName: String
    let size: Int64
    let safety: LibraryCacheSafety
    let appName: String?
    let isAppInstalled: Bool?
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String {
        appName ?? folderName
    }

    var explanation: String {
        switch safety {
        case .safeToDelete:
            return "Cache data for \(displayName). Deleting causes a temporary slowdown while the app rebuilds its cache. No data loss."
        case .appData:
            if let isInstalled = isAppInstalled, !isInstalled {
                return "\(displayName) cache data, but the app is no longer installed. Safe to delete."
            }
            return "\(displayName) cache data. Leave alone unless you're uninstalling the app."
        case .system:
            return "macOS system cache managed by Apple. Never touch this — macOS handles it automatically."
        }
    }

    init(
        path: String,
        folderName: String,
        size: Int64,
        safety: LibraryCacheSafety,
        appName: String? = nil,
        isAppInstalled: Bool? = nil
    ) {
        self.path = path
        self.folderName = folderName
        self.size = size
        self.safety = safety
        self.appName = appName
        self.isAppInstalled = isAppInstalled

        switch safety {
        case .safeToDelete:
            self.status = .safe
        case .appData:
            if let isInstalled = isAppInstalled, !isInstalled {
                self.status = .orphaned
            } else {
                self.status = .warning
            }
        case .system:
            self.status = .system
        }

        self.isSelected = false
    }
}
