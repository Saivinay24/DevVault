import Foundation

/// Service for querying git repository info
actor GitInfoService {
    static let shared = GitInfoService()

    private let shell = ShellCommandService.shared

    /// Check if a directory is inside a git repository
    func isGitRepo(at path: String) async -> Bool {
        let result = await shell.run("git", arguments: ["rev-parse", "--git-dir"], currentDirectory: path)
        return result.succeeded
    }

    /// Get the date of the last git commit in ISO format
    func lastCommitDate(at path: String) async -> Date? {
        let result = await shell.run("git", arguments: ["log", "-1", "--format=%cI"], currentDirectory: path)
        guard result.succeeded, !result.output.isEmpty else { return nil }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        // Try with fractional seconds first, then without
        if let date = formatter.date(from: result.output) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: result.output)
    }

    /// Get both git status and last commit in one call
    func gitInfo(at path: String) async -> (isGitRepo: Bool, lastCommit: Date?) {
        let isRepo = await isGitRepo(at: path)
        guard isRepo else { return (false, nil) }
        let lastCommit = await lastCommitDate(at: path)
        return (true, lastCommit)
    }
}
