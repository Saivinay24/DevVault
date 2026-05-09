import Foundation

/// Scans the filesystem for Python virtual environments
actor PythonEnvScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared
    private let gitService = GitInfoService.shared

    /// Scan for all Python virtual environments starting from home directory
    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [PythonEnvironment] {
        let homeURL = URL(fileURLWithPath: Constants.homeDir)
        var environments: [PythonEnvironment] = []

        progressHandler("Scanning for Python environments...")

        // Find all .venv and venv directories
        let venvPaths = await findVenvDirectories(startingFrom: homeURL)

        for (index, venvPath) in venvPaths.enumerated() {
            progressHandler("Analyzing Python env \(index + 1)/\(venvPaths.count): \(venvPath.lastPathComponent)")

            if let  env = await analyzeVenv(at: venvPath) {
                environments.append(env)
            }
        }

        // Sort: orphaned first, then stale, then active
        environments.sort { $0.status.sortOrder < $1.status.sortOrder }

        return environments
    }

    /// Find all directories named .venv or venv that contain pyvenv.cfg
    private func findVenvDirectories(startingFrom root: URL) async -> [URL] {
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

            // Skip system/hidden directories we don't want to scan
            if Constants.skipDirectories.contains(name) || name == "node_modules" {
                enumerator.skipDescendants()
                continue
            }

            // Check if this is a venv directory
            if Constants.pythonVenvNames.contains(name) {
                let fullURL = root.appending(path: url.relativePath)
                let pyvenvCfg = fullURL.appending(path: "pyvenv.cfg")
                if fileManager.fileExists(atPath: pyvenvCfg.path) {
                    results.append(fullURL)
                }
                enumerator.skipDescendants()
            }
        }

        return results
    }

    /// Analyze a single venv directory for full metadata
    private func analyzeVenv(at url: URL) async -> PythonEnvironment? {
        let path = url.path
        let parentURL = url.deletingLastPathComponent()
        let parentPath = parentURL.path

        // Calculate size
        let size = await sizeCalculator.calculateSize(at: path)

        // Read Python version from pyvenv.cfg
        let pythonVersion = readPythonVersion(from: url)

        // Get modification date
        let lastModified = await sizeCalculator.modificationDate(at: path)

        // Check for manifest files in parent
        let hasRequirements = fileManager.fileExists(atPath: parentURL.appending(path: "requirements.txt").path)
        let hasPyproject = fileManager.fileExists(atPath: parentURL.appending(path: "pyproject.toml").path)
        let hasUvLock = fileManager.fileExists(atPath: parentURL.appending(path: "uv.lock").path)

        // Check git info
        let gitInfo = await gitService.gitInfo(at: parentPath)

        // Determine status
        let status = determineStatus(
            parentPath: parentPath,
            lastModified: lastModified,
            lastGitCommit: gitInfo.lastCommit,
            isGitRepo: gitInfo.isGitRepo,
            hasManifest: hasRequirements || hasPyproject || hasUvLock
        )

        return PythonEnvironment(
            path: path,
            parentProject: parentURL.lastPathComponent,
            size: size,
            pythonVersion: pythonVersion,
            lastModified: lastModified,
            hasRequirements: hasRequirements,
            hasPyproject: hasPyproject,
            hasUvLock: hasUvLock,
            isGitRepo: gitInfo.isGitRepo,
            lastGitCommit: gitInfo.lastCommit,
            status: status
        )
    }

    /// Read Python version from pyvenv.cfg
    private func readPythonVersion(from venvURL: URL) -> String? {
        let cfgURL = venvURL.appending(path: "pyvenv.cfg")
        guard let contents = try? String(contentsOf: cfgURL, encoding: .utf8) else { return nil }

        for line in contents.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.lowercased().hasPrefix("version") {
                let parts = trimmed.split(separator: "=", maxSplits: 1)
                if parts.count == 2 {
                    return parts[1].trimmingCharacters(in: .whitespaces)
                }
            }
        }
        return nil
    }

    /// Determine the status of a Python environment
    private func determineStatus(
        parentPath: String,
        lastModified: Date?,
        lastGitCommit: Date?,
        isGitRepo: Bool,
        hasManifest: Bool
    ) -> ItemStatus {
        // Check if parent directory is essentially empty (orphaned)
        let parentContents = (try? fileManager.contentsOfDirectory(atPath: parentPath)) ?? []
        let meaningfulContents = parentContents.filter { !$0.hasPrefix(".") && $0 != ".venv" && $0 != "venv" }
        if meaningfulContents.isEmpty {
            return .orphaned
        }

        // No manifest file
        if !hasManifest {
            return .noManifest
        }

        // Check staleness
        let referenceDate = lastGitCommit ?? lastModified
        if let date = referenceDate, date.isOlderThan(days: Constants.staleDaysThreshold) {
            return .stale
        }

        // Recent activity + manifest = active
        if isGitRepo, let commit = lastGitCommit, !commit.isOlderThan(days: Constants.staleDaysThreshold) {
            return .active
        }

        // Has manifest but no git or unknown date — still probably active
        if hasManifest {
            return .active
        }

        return .stale
    }
}
