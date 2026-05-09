import Foundation

/// Represents a package manager cache location
final class PackageCache: ObservableObject, Identifiable {
    let id = UUID()
    let managerName: String
    let cachePath: String
    let size: Int64
    let clearCommand: String
    let isFullClearSafe: Bool
    let specialNote: String?
    let isInstalled: Bool
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String { managerName }

    var explanation: String {
        if !isFullClearSafe {
            return specialNote ?? "Partial clear only. Full deletion may break existing projects."
        }
        switch managerName.lowercased() {
        case "pip":
            return "Downloaded package archives. Deleting only means pip re-downloads on next install. Your installed packages are unaffected."
        case "uv":
            return "uv wheel cache. Clearing means uv re-downloads packages on next install. Existing environments are unaffected."
        case "npm":
            return "npm download cache. Clearing means npm re-downloads packages on next install. Existing node_modules are unaffected."
        case "homebrew":
            return "Downloaded Homebrew formula archives. Already installed, safe to remove. Homebrew re-downloads if you reinstall."
        case "pnpm":
            return "Do not fully delete this. pnpm uses hard links — your node_modules folders point directly here. Use `pnpm store prune` to safely remove unused packages only."
        case "cargo":
            return "Cargo registry cache. Per-project clean only via `cargo clean`. Removing may slow builds."
        case "maven", "gradle":
            return "Build dependency cache. Removing will cause re-downloads on next build. Flag only — manual management recommended."
        default:
            return "Package manager cache. Safe to clear — packages will be re-downloaded when needed."
        }
    }

    init(
        managerName: String,
        cachePath: String,
        size: Int64,
        clearCommand: String,
        isFullClearSafe: Bool,
        specialNote: String? = nil,
        isInstalled: Bool = true,
        status: ItemStatus = .safe
    ) {
        self.managerName = managerName
        self.cachePath = cachePath
        self.size = size
        self.clearCommand = clearCommand
        self.isFullClearSafe = isFullClearSafe
        self.specialNote = specialNote
        self.isInstalled = isInstalled
        self.status = isFullClearSafe ? .safe : .warning
        self.isSelected = false
    }
}
