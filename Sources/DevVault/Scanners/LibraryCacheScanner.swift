import Foundation

/// Scans ~/Library/Caches and categorizes each entry
actor LibraryCacheScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared

    /// Known safe-to-clear cache identifiers
    private let safeToDeletePatterns: Set<String> = [
        "pip", "Homebrew", "npm", "yarn", "pnpm",
        "com.spotify.client", "com.google.Chrome",
        "com.microsoft.VSCode", "com.brave.Browser",
        "com.discord", "org.mozilla.firefox",
        "com.tinyspeck.slackmacgap", // Slack
    ]

    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [LibraryCacheEntry] {
        var entries: [LibraryCacheEntry] = []
        progressHandler("Scanning ~/Library/Caches...")

        guard let contents = try? fileManager.contentsOfDirectory(atPath: Constants.libraryCachesPath) else { return entries }

        let installedApps = getInstalledAppBundleIds()

        for (index, folder) in contents.enumerated() {
            if index % 10 == 0 {
                progressHandler("Analyzing cache \(index + 1)/\(contents.count)")
            }

            guard !folder.hasPrefix(".") else { continue }
            let folderPath = "\(Constants.libraryCachesPath)/\(folder)"

            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: folderPath, isDirectory: &isDir), isDir.boolValue else { continue }

            let size = await sizeCalculator.calculateSize(at: folderPath)
            guard size > 0 else { continue }

            let safety = classifySafety(folder: folder)
            let appName = resolveAppName(from: folder)
            let isInstalled = installedApps.contains(folder.lowercased())

            entries.append(LibraryCacheEntry(
                path: folderPath, folderName: folder, size: size,
                safety: safety, appName: appName, isAppInstalled: isInstalled
            ))
        }

        entries.sort { $0.size > $1.size }
        return entries
    }

    private func classifySafety(folder: String) -> LibraryCacheSafety {
        // System caches — never touch
        for prefix in Constants.systemCachePrefixes {
            if folder.hasPrefix(prefix) { return .system }
        }

        // Known safe patterns
        for pattern in safeToDeletePatterns {
            if folder.localizedCaseInsensitiveContains(pattern) { return .safeToDelete }
        }

        // Anything else is app data
        return .appData
    }

    private func resolveAppName(from folder: String) -> String {
        // Try to get a readable name from bundle ID
        if folder.contains(".") {
            let parts = folder.split(separator: ".")
            if let last = parts.last {
                return String(last).capitalized
            }
        }
        return folder
    }

    private func getInstalledAppBundleIds() -> Set<String> {
        var ids = Set<String>()
        if let apps = try? fileManager.contentsOfDirectory(atPath: Constants.applicationsPath) {
            for app in apps where app.hasSuffix(".app") {
                let plistPath = "\(Constants.applicationsPath)/\(app)/Contents/Info.plist"
                if let plist = NSDictionary(contentsOfFile: plistPath),
                   let bundleId = plist["CFBundleIdentifier"] as? String {
                    ids.insert(bundleId.lowercased())
                }
            }
        }
        return ids
    }
}
