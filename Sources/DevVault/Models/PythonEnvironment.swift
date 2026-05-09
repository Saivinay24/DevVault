import Foundation

/// Represents a discovered Python virtual environment
final class PythonEnvironment: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let parentProject: String
    let size: Int64
    let pythonVersion: String?
    let lastModified: Date?
    let hasRequirements: Bool
    let hasPyproject: Bool
    let hasUvLock: Bool
    let isGitRepo: Bool
    let lastGitCommit: Date?
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String {
        let url = URL(fileURLWithPath: path)
        let parentURL = url.deletingLastPathComponent()
        return parentURL.lastPathComponent
    }

    var manifestType: String? {
        if hasPyproject { return "pyproject.toml" }
        if hasRequirements { return "requirements.txt" }
        if hasUvLock { return "uv.lock" }
        return nil
    }

    var explanation: String {
        switch status {
        case .active:
            let manifest = manifestType ?? "manifest"
            return "Active Python environment for \"\(displayName)\". Recreatable with \(manifest) if needed."
        case .stale:
            let days = lastModified.map { Calendar.current.dateComponents([.day], from: $0, to: Date()).day ?? 0 } ?? 0
            let manifest = manifestType ?? "a manifest file"
            return "Python environment last used \(days) days ago. Recreatable with `pip install -r \(manifest)` if needed."
        case .orphaned:
            return "Orphaned Python environment — parent project folder is gone or empty. Safe to delete."
        case .noManifest:
            return "Python environment with no requirements.txt or pyproject.toml. Cannot be easily recreated — delete with caution."
        default:
            return status.explanation
        }
    }

    init(
        path: String,
        parentProject: String,
        size: Int64,
        pythonVersion: String?,
        lastModified: Date?,
        hasRequirements: Bool,
        hasPyproject: Bool,
        hasUvLock: Bool,
        isGitRepo: Bool,
        lastGitCommit: Date?,
        status: ItemStatus
    ) {
        self.path = path
        self.parentProject = parentProject
        self.size = size
        self.pythonVersion = pythonVersion
        self.lastModified = lastModified
        self.hasRequirements = hasRequirements
        self.hasPyproject = hasPyproject
        self.hasUvLock = hasUvLock
        self.isGitRepo = isGitRepo
        self.lastGitCommit = lastGitCommit
        self.status = status
        self.isSelected = status.isPreChecked
    }
}
