import Foundation

/// Scans a user-specified project folder for size breakdown
actor ProjectScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared
    private let gitService = GitInfoService.shared

    func scan(rootPath: String, progressHandler: @Sendable (String) -> Void = { _ in }) async -> [ProjectEntry] {
        var entries: [ProjectEntry] = []
        progressHandler("Scanning projects in \(rootPath)...")

        guard let contents = try? fileManager.contentsOfDirectory(atPath: rootPath) else { return entries }

        let projectDirs = contents.filter { name in
            !name.hasPrefix(".") && {
                var isDir: ObjCBool = false
                return fileManager.fileExists(atPath: "\(rootPath)/\(name)", isDirectory: &isDir) && isDir.boolValue
            }()
        }

        for (index, dir) in projectDirs.enumerated() {
            progressHandler("Analyzing project \(index + 1)/\(projectDirs.count): \(dir)")
            let projectPath = "\(rootPath)/\(dir)"
            if let entry = await analyzeProject(at: projectPath, name: dir) {
                entries.append(entry)
            }
        }

        entries.sort { $0.breakdown.cleanable > $1.breakdown.cleanable }
        return entries
    }

    private func analyzeProject(at path: String, name: String) async -> ProjectEntry? {
        var breakdown = ProjectSizeBreakdown()

        guard let contents = try? fileManager.contentsOfDirectory(atPath: path) else { return nil }

        for item in contents {
            let itemPath = "\(path)/\(item)"
            let size = await sizeCalculator.calculateSize(at: itemPath)

            if Constants.pythonVenvNames.contains(item) {
                breakdown.venvSize += size
            } else if item == "node_modules" {
                breakdown.nodeModulesSize += size
            } else if item == ".git" {
                breakdown.gitSize += size
            } else if Constants.buildArtifactNames.contains(item) {
                breakdown.buildArtifacts += size
            } else {
                breakdown.sourceCode += size
            }
        }

        let totalSize = breakdown.total
        guard totalSize > 0 else { return nil }

        let gitInfo = await gitService.gitInfo(at: path)
        let hasVenv = contents.contains(where: { Constants.pythonVenvNames.contains($0) })
        let hasNodeModules = contents.contains("node_modules")
        let hasBuildArtifacts = contents.contains(where: { Constants.buildArtifactNames.contains($0) })

        let status: ItemStatus
        if !gitInfo.isGitRepo {
            status = .orphaned
        } else if let commit = gitInfo.lastCommit, commit.isOlderThan(days: Constants.staleDaysThreshold) {
            status = .stale
        } else {
            status = .active
        }

        return ProjectEntry(
            path: path, name: name, totalSize: totalSize, breakdown: breakdown,
            lastGitCommit: gitInfo.lastCommit, isGitRepo: gitInfo.isGitRepo,
            hasVenv: hasVenv, hasNodeModules: hasNodeModules,
            hasBuildArtifacts: hasBuildArtifacts, status: status
        )
    }
}
