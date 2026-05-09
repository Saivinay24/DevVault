import Foundation

/// Scans for AI tool caches: models, recordings, updater leftovers, orphaned app data
actor AIToolCacheScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared

    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [AIToolCache] {
        var items: [AIToolCache] = []
        progressHandler("Scanning AI tool caches...")

        // Model weights
        items += await scanModelWeights(progressHandler: progressHandler)
        // Browser recordings
        items += await scanBrowserRecordings(progressHandler: progressHandler)
        // Updater leftovers
        items += await scanUpdaterLeftovers(progressHandler: progressHandler)
        // Orphaned app data
        items += await scanOrphanedAppData(progressHandler: progressHandler)

        items.sort { $0.size > $1.size }
        return items
    }

    // MARK: - Model Weights

    private func scanModelWeights(progressHandler: @Sendable (String) -> Void) async -> [AIToolCache] {
        var items: [AIToolCache] = []

        let modelLocations: [(name: String, path: String)] = [
            ("HuggingFace", Constants.huggingfaceCachePath),
            ("Whisper", Constants.whisperCachePath),
            ("CLIP", Constants.clipCachePath),
            ("Ollama", Constants.ollamaModelsPath),
            ("Torch Hub", Constants.torchHubPath),
        ]

        for location in modelLocations {
            guard fileManager.fileExists(atPath: location.path) else { continue }
            progressHandler("Scanning \(location.name) models...")

            // For HuggingFace and Ollama, list individual models
            if location.name == "HuggingFace" {
                items += await scanHuggingFaceModels()
            } else if location.name == "Ollama" {
                items += await scanOllamaModels()
            } else {
                let size = await sizeCalculator.calculateSize(at: location.path)
                if size > 0 {
                    let lastAccessed = await sizeCalculator.modificationDate(at: location.path)
                    items.append(AIToolCache(path: location.path, toolName: location.name, cacheType: .modelWeights, size: size, lastAccessed: lastAccessed))
                }
            }
        }
        return items
    }

    private func scanHuggingFaceModels() async -> [AIToolCache] {
        var items: [AIToolCache] = []
        guard let contents = try? fileManager.contentsOfDirectory(atPath: Constants.huggingfaceCachePath) else { return items }

        for modelDir in contents where modelDir.hasPrefix("models--") {
            let fullPath = "\(Constants.huggingfaceCachePath)/\(modelDir)"
            let size = await sizeCalculator.calculateSize(at: fullPath)
            let modelName = modelDir.replacingOccurrences(of: "models--", with: "").replacingOccurrences(of: "--", with: "/")
            let lastAccessed = await sizeCalculator.modificationDate(at: fullPath)
            items.append(AIToolCache(path: fullPath, toolName: "HuggingFace", cacheType: .modelWeights, itemName: modelName, size: size, lastAccessed: lastAccessed))
        }
        return items
    }

    private func scanOllamaModels() async -> [AIToolCache] {
        var items: [AIToolCache] = []
        let manifestPath = "\(Constants.ollamaModelsPath)/manifests/registry.ollama.ai/library"
        guard let models = try? fileManager.contentsOfDirectory(atPath: manifestPath) else { return items }

        for model in models {
            let blobsPath = "\(Constants.ollamaModelsPath)/blobs"
            let size = await sizeCalculator.calculateSize(at: blobsPath)
            let lastAccessed = await sizeCalculator.modificationDate(at: "\(manifestPath)/\(model)")
            items.append(AIToolCache(path: "\(manifestPath)/\(model)", toolName: "Ollama", cacheType: .modelWeights, itemName: model, size: size / max(1, Int64(models.count)), lastAccessed: lastAccessed))
        }
        return items
    }

    // MARK: - Browser Recordings

    private func scanBrowserRecordings(progressHandler: @Sendable (String) -> Void) async -> [AIToolCache] {
        var items: [AIToolCache] = []
        progressHandler("Scanning browser recordings...")

        let recordingPaths: [(name: String, path: String)] = [
            ("Gemini CLI", Constants.geminiBrowserRecordingsPath),
        ]

        for loc in recordingPaths {
            guard fileManager.fileExists(atPath: loc.path) else { continue }
            let size = await sizeCalculator.calculateSize(at: loc.path)
            if size > 0 {
                items.append(AIToolCache(path: loc.path, toolName: loc.name, cacheType: .browserRecordings, size: size))
            }
        }

        // Scan for tempmediaStorage folders
        let geminiBase = "\(Constants.homeDir)/.gemini"
        if fileManager.fileExists(atPath: geminiBase) {
            if let enumerator = fileManager.enumerator(at: URL(fileURLWithPath: geminiBase), includingPropertiesForKeys: [.isDirectoryKey], options: [], errorHandler: nil) {
                for case let url as URL in enumerator {
                    if url.lastPathComponent == Constants.geminiTempMediaPattern {
                        let size = await sizeCalculator.calculateSize(at: url.path)
                        if size > 0 {
                            items.append(AIToolCache(path: url.path, toolName: "Gemini CLI", cacheType: .browserRecordings, itemName: "Temp Media Storage", size: size))
                        }
                    }
                }
            }
        }

        return items
    }

    // MARK: - Updater Leftovers

    private func scanUpdaterLeftovers(progressHandler: @Sendable (String) -> Void) async -> [AIToolCache] {
        var items: [AIToolCache] = []
        progressHandler("Scanning updater leftovers...")

        guard let cacheContents = try? fileManager.contentsOfDirectory(atPath: Constants.libraryCachesPath) else { return items }

        for folder in cacheContents {
            let folderPath = "\(Constants.libraryCachesPath)/\(folder)"
            let shipItPath = "\(folderPath)/\(Constants.shipItCachePattern)"

            if fileManager.fileExists(atPath: shipItPath) {
                let size = await sizeCalculator.calculateSize(at: shipItPath)
                if size > 0 {
                    let appName: String
                    if folder.contains("cursor") || folder.contains("Cursor") {
                        appName = "Cursor"
                    } else if folder.contains("claude") || folder.contains("Claude") || folder.contains("anthropic") {
                        appName = "Claude Desktop"
                    } else {
                        appName = folder
                    }
                    items.append(AIToolCache(path: shipItPath, toolName: appName, cacheType: .updaterLeftovers, size: size))
                }
            }
        }
        return items
    }

    // MARK: - Orphaned App Data

    private func scanOrphanedAppData(progressHandler: @Sendable (String) -> Void) async -> [AIToolCache] {
        var items: [AIToolCache] = []
        progressHandler("Scanning for orphaned app data...")

        guard let supportContents = try? fileManager.contentsOfDirectory(atPath: Constants.libraryAppSupportPath) else { return items }

        let appInfo = getInstalledAppInfo()

        for folder in supportContents {
            let folderPath = "\(Constants.libraryAppSupportPath)/\(folder)"

            // Skip hidden, Apple system, and known-safe folders
            if folder.hasPrefix(".") { continue }
            if isKnownSafeFolder(folder) { continue }

            // Check if this folder matches any installed app
            if isMatchedToInstalledApp(folder: folder, appInfo: appInfo) { continue }

            let size = await sizeCalculator.calculateSize(at: folderPath)
            if size > 50_000_000 { // Only flag if > 50MB
                let appName = cleanAppName(from: folder)
                items.append(AIToolCache(path: folderPath, toolName: appName, cacheType: .orphanedAppData, size: size))
            }
        }
        return items
    }

    /// Collects installed app names, bundle IDs, and name fragments for matching
    private struct AppMatchInfo {
        var fullNames: Set<String> = []      // "google chrome", "visual studio code"
        var bundleIds: Set<String> = []       // "com.google.chrome"
        var bundlePrefixes: Set<String> = []  // "com.google", "com.microsoft"
        var nameFragments: Set<String> = []   // "google", "chrome", "visual", "studio", "code"
    }

    private func getInstalledAppInfo() -> AppMatchInfo {
        var info = AppMatchInfo()
        guard let apps = try? fileManager.contentsOfDirectory(atPath: Constants.applicationsPath) else { return info }

        for app in apps where app.hasSuffix(".app") {
            let appName = app.replacingOccurrences(of: ".app", with: "")
            info.fullNames.insert(appName.lowercased())

            // Extract individual words as fragments (e.g. "Google Chrome" → "google", "chrome")
            for word in appName.lowercased().split(separator: " ") {
                let w = String(word)
                if w.count > 2 { // Skip tiny words like "by", "or"
                    info.nameFragments.insert(w)
                }
            }

            // Read bundle ID from Info.plist
            let plistPath = "\(Constants.applicationsPath)/\(app)/Contents/Info.plist"
            if let plist = NSDictionary(contentsOfFile: plistPath),
               let bundleId = plist["CFBundleIdentifier"] as? String {
                info.bundleIds.insert(bundleId.lowercased())
                // Extract bundle prefix (e.g. "com.google" from "com.google.Chrome")
                let parts = bundleId.lowercased().split(separator: ".")
                if parts.count >= 2 {
                    info.bundlePrefixes.insert("\(parts[0]).\(parts[1])")
                }
            }
        }
        return info
    }

    /// Check if a folder in Application Support matches any installed app
    private func isMatchedToInstalledApp(folder: String, appInfo: AppMatchInfo) -> Bool {
        let lowerFolder = folder.lowercased()

        // Direct name match: folder "Google Chrome" matches app "Google Chrome"
        if appInfo.fullNames.contains(lowerFolder) { return true }

        // Fragment match: folder "Google" matches because "google" is a word in "Google Chrome"
        if appInfo.nameFragments.contains(lowerFolder) { return true }

        // Bundle ID match: folder "com.google.Chrome" matches bundle ID
        if appInfo.bundleIds.contains(lowerFolder) { return true }

        // Bundle prefix match: folder "com.google.something" matches if "com.google" prefix exists
        if lowerFolder.contains(".") {
            let parts = lowerFolder.split(separator: ".")
            if parts.count >= 2 {
                let prefix = "\(parts[0]).\(parts[1])"
                if appInfo.bundlePrefixes.contains(prefix) { return true }
            }
        }

        // Substring match: folder contains an installed app's key word
        for fragment in appInfo.nameFragments {
            if fragment.count > 3 && lowerFolder.contains(fragment) { return true }
        }

        return false
    }

    /// Folders that should NEVER be flagged as orphaned — major vendors, system services, IDEs
    private func isKnownSafeFolder(_ name: String) -> Bool {
        let knownSafe: Set<String> = [
            // Apple / System
            "com.apple.", "Apple", "AddressBook", "Accounts", "Knowledge",
            "CallHistoryDB", "CloudDocs", "SyncServices", "CrashReporter",
            // Major vendors
            "Google", "Microsoft", "Code", "JetBrains", "Adobe",
            "Mozilla", "Firefox", "Slack", "Discord", "Spotify",
            "Zoom", "1Password", "Dropbox", "iterm2", "iTerm2",
            // Dev tools
            "com.microsoft.VSCode", "com.jetbrains.", "com.github.",
            "com.googlecode.", "com.todesktop.",
        ]
        return knownSafe.contains { name.hasPrefix($0) || name == $0 }
    }

    private func cleanAppName(from folder: String) -> String {
        // Convert bundle IDs to app names
        var name = folder
        if name.hasPrefix("com.") || name.hasPrefix("org.") || name.hasPrefix("io.") {
            let parts = name.split(separator: ".")
            if let last = parts.last { name = String(last) }
        }
        return name
    }
}
