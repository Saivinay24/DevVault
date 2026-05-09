import AppKit
import Foundation

/// Service for moving items to macOS Trash (never rm -rf)
actor TrashService {
    static let shared = TrashService()

    struct TrashResult {
        let path: String
        let success: Bool
        let error: String?
        let resultingURL: URL?
    }

    /// Move a single item to Trash using NSWorkspace API
    @MainActor
    func moveToTrash(path: String) async -> TrashResult {
        let url = URL(fileURLWithPath: path)

        do {
            var resultingURL: NSURL?
            try NSWorkspace.shared.recycle([url], completionHandler: { trashedURLs, error in
                // Completion handler - but we handle synchronously below
            })

            // Use FileManager's trashItem as a more reliable synchronous API
            var trashedURL: NSURL?
            try FileManager.default.trashItem(at: url, resultingItemURL: &trashedURL)

            return TrashResult(
                path: path,
                success: true,
                error: nil,
                resultingURL: trashedURL as URL?
            )
        } catch {
            return TrashResult(
                path: path,
                success: false,
                error: error.localizedDescription,
                resultingURL: nil
            )
        }
    }

    /// Move multiple items to Trash, returning results for each
    @MainActor
    func moveToTrash(paths: [String]) async -> [TrashResult] {
        var results: [TrashResult] = []
        for path in paths {
            let result = await moveToTrash(path: path)
            results.append(result)
        }
        return results
    }

    /// Run a cache clear command (e.g., `pip cache purge`)
    func runClearCommand(_ command: String) async -> ShellCommandService.CommandResult {
        await ShellCommandService.shared.runShell(command)
    }
}
