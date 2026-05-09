import Foundation

/// Scans the filesystem for node_modules directories
actor NodeModulesScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared
    private let gitService = GitInfoService.shared

    /// Scan for all node_modules directories starting from home
    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [NodeModulesEntry] {
        let homeURL = URL(fileURLWithPath: Constants.homeDir)
        var entries: [NodeModulesEntry] = []

        progressHandler("Scanning for node_modules...")

        let modulePaths = await findNodeModulesDirectories(startingFrom: homeURL)

        for (index, modulePath) in modulePaths.enumerated() {
            progressHandler("Analyzing node_modules \(index + 1)/\(modulePaths.count)")

            if let entry = await analyzeNodeModules(at: modulePath) {
                entries.append(entry)
            }
        }

        entries.sort { $0.status.sortOrder < $1.status.sortOrder }
        return entries
    }

    private func findNodeModulesDirectories(startingFrom root: URL) async -> [URL] {
        var results: [URL] = []

        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.producesRelativePathURLs],
            errorHandler: { _, _ in true }
        ) else {
            return results
        }

        for case let url as URL in enumerator {
            let name = url.lastPathComponent

            if Constants.skipDirectories.contains(name) {
                enumerator.skipDescendants()
                continue
            }

            if name == Constants.nodeModulesName {
                let fullURL = root.appending(path: url.relativePath)
                results.append(fullURL)
                enumerator.skipDescendants()
            }
        }

        return results
    }

    private func analyzeNodeModules(at url: URL) async -> NodeModulesEntry? {
        let path = url.path
        let projectURL = url.deletingLastPathComponent()
        let projectPath = projectURL.path

        let size = await sizeCalculator.calculateSize(at: path)
        let lastModified = await sizeCalculator.modificationDate(at: path)

        // Check for package.json
        let hasPackageJson = fileManager.fileExists(atPath: projectURL.appending(path: "package.json").path)

        // Check for lockfiles
        var hasLockfile = false
        var lockfileType: String?
        for lockfileName in Constants.lockfileNames {
            if fileManager.fileExists(atPath: projectURL.appending(path: lockfileName).path) {
                hasLockfile = true
                lockfileType = lockfileName
                break
            }
        }

        // Check if inside AI tool folder
        let (isAI, aiName) = checkIfInsideAIToolFolder(path: path)

        // Git info
        let gitInfo = await gitService.gitInfo(at: projectPath)

        // Determine status
        let status = determineStatus(
            projectPath: projectPath,
            lastModified: lastModified,
            lastGitCommit: gitInfo.lastCommit,
            isGitRepo: gitInfo.isGitRepo,
            hasPackageJson: hasPackageJson,
            isInsideAIToolFolder: isAI
        )

        return NodeModulesEntry(
            path: path,
            projectPath: projectPath,
            size: size,
            lastModified: lastModified,
            hasPackageJson: hasPackageJson,
            hasLockfile: hasLockfile,
            lockfileType: lockfileType,
            isInsideAIToolFolder: isAI,
            aiToolName: aiName,
            isGitRepo: gitInfo.isGitRepo,
            lastGitCommit: gitInfo.lastCommit,
            status: status
        )
    }

    private func checkIfInsideAIToolFolder(path: String) -> (Bool, String?) {
        let lowered = path.lowercased()
        for pattern in Constants.aiToolScratchPatterns {
            if lowered.contains(pattern) {
                let toolName: String
                switch pattern {
                case ".gemini": toolName = "Gemini"
                case ".cursor": toolName = "Cursor"
                case ".claude": toolName = "Claude"
                case ".codex": toolName = "Codex"
                default: toolName = pattern
                }
                return (true, toolName)
            }
        }
        return (false, nil)
    }

    private func determineStatus(
        projectPath: String,
        lastModified: Date?,
        lastGitCommit: Date?,
        isGitRepo: Bool,
        hasPackageJson: Bool,
        isInsideAIToolFolder: Bool
    ) -> ItemStatus {
        if isInsideAIToolFolder {
            return .orphaned
        }

        if !hasPackageJson {
            return .noManifest
        }

        let parentContents = (try? fileManager.contentsOfDirectory(atPath: projectPath)) ?? []
        let meaningful = parentContents.filter { $0 != "node_modules" && !$0.hasPrefix(".") }
        if meaningful.isEmpty {
            return .orphaned
        }

        let referenceDate = lastGitCommit ?? lastModified
        if let date = referenceDate, date.isOlderThan(days: Constants.staleDaysThreshold) {
            return .stale
        }

        if isGitRepo, let commit = lastGitCommit, !commit.isOlderThan(days: Constants.staleDaysThreshold) {
            return .active
        }

        return .active
    }
}
