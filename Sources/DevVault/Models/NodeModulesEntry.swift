import Foundation

/// Represents a discovered node_modules directory
final class NodeModulesEntry: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let projectPath: String
    let size: Int64
    let lastModified: Date?
    let hasPackageJson: Bool
    let hasLockfile: Bool
    let lockfileType: String?
    let isInsideAIToolFolder: Bool
    let aiToolName: String?
    let isGitRepo: Bool
    let lastGitCommit: Date?
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String {
        let url = URL(fileURLWithPath: projectPath)
        return url.lastPathComponent
    }

    var explanation: String {
        switch status {
        case .active:
            let lock = lockfileType ?? "package-lock.json"
            return "Active Node.js project \"\(displayName)\". Recreatable with `npm install` using \(lock)."
        case .stale:
            return "Node modules for \"\(displayName)\" — no recent activity. Recreatable with `npm install`."
        case .orphaned:
            if isInsideAIToolFolder {
                return "node_modules inside \(aiToolName ?? "AI tool") scratch folder. Almost certainly disposable."
            }
            return "Orphaned node_modules — parent project folder appears abandoned. Safe to delete."
        case .noManifest:
            return "node_modules with no package.json. Cannot be easily recreated."
        default:
            return status.explanation
        }
    }

    init(
        path: String,
        projectPath: String,
        size: Int64,
        lastModified: Date?,
        hasPackageJson: Bool,
        hasLockfile: Bool,
        lockfileType: String?,
        isInsideAIToolFolder: Bool,
        aiToolName: String?,
        isGitRepo: Bool,
        lastGitCommit: Date?,
        status: ItemStatus
    ) {
        self.path = path
        self.projectPath = projectPath
        self.size = size
        self.lastModified = lastModified
        self.hasPackageJson = hasPackageJson
        self.hasLockfile = hasLockfile
        self.lockfileType = lockfileType
        self.isInsideAIToolFolder = isInsideAIToolFolder
        self.aiToolName = aiToolName
        self.isGitRepo = isGitRepo
        self.lastGitCommit = lastGitCommit
        self.status = status
        self.isSelected = status.isPreChecked
    }
}
