import Foundation

/// Breakdown of a project's disk usage by type
struct ProjectSizeBreakdown {
    var sourceCode: Int64 = 0
    var venvSize: Int64 = 0
    var nodeModulesSize: Int64 = 0
    var gitSize: Int64 = 0
    var buildArtifacts: Int64 = 0
    var other: Int64 = 0

    var total: Int64 {
        sourceCode + venvSize + nodeModulesSize + gitSize + buildArtifacts + other
    }

    var cleanable: Int64 {
        venvSize + nodeModulesSize + buildArtifacts
    }
}

/// Represents a project folder discovered by the Project Scanner
final class ProjectEntry: ObservableObject, Identifiable {
    let id = UUID()
    let path: String
    let name: String
    let totalSize: Int64
    let breakdown: ProjectSizeBreakdown
    let lastGitCommit: Date?
    let isGitRepo: Bool
    let hasVenv: Bool
    let hasNodeModules: Bool
    let hasBuildArtifacts: Bool
    let status: ItemStatus

    @Published var isSelected: Bool

    var displayName: String { name }

    var cleanableSize: Int64 { breakdown.cleanable }

    var explanation: String {
        let cleanableStr = ByteCountFormatter.string(fromByteCount: cleanableSize, countStyle: .file)
        switch status {
        case .active:
            return "Active project with recent git activity. \(cleanableStr) can be cleaned and restored with one command."
        case .stale:
            let days = lastGitCommit.map { Calendar.current.dateComponents([.day], from: $0, to: Date()).day ?? 0 } ?? 0
            return "No git activity in \(days) days. \(cleanableStr) of environments and dependencies can be cleaned."
        case .orphaned:
            return "No git repository found. Appears to be an abandoned or scratch project."
        default:
            return status.explanation
        }
    }

    init(
        path: String,
        name: String,
        totalSize: Int64,
        breakdown: ProjectSizeBreakdown,
        lastGitCommit: Date?,
        isGitRepo: Bool,
        hasVenv: Bool,
        hasNodeModules: Bool,
        hasBuildArtifacts: Bool,
        status: ItemStatus
    ) {
        self.path = path
        self.name = name
        self.totalSize = totalSize
        self.breakdown = breakdown
        self.lastGitCommit = lastGitCommit
        self.isGitRepo = isGitRepo
        self.hasVenv = hasVenv
        self.hasNodeModules = hasNodeModules
        self.hasBuildArtifacts = hasBuildArtifacts
        self.status = status
        self.isSelected = false
    }
}
