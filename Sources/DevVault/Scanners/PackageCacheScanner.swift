import Foundation

/// Scans known package manager cache locations
actor PackageCacheScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared

    struct CacheDefinition {
        let name: String
        let path: String
        let clearCommand: String
        let isFullClearSafe: Bool
        let specialNote: String?
        let checkCommand: String?

        init(name: String, path: String, clearCommand: String, isFullClearSafe: Bool = true, specialNote: String? = nil, checkCommand: String? = nil) {
            self.name = name
            self.path = path
            self.clearCommand = clearCommand
            self.isFullClearSafe = isFullClearSafe
            self.specialNote = specialNote
            self.checkCommand = checkCommand
        }
    }

    private let cacheDefinitions: [CacheDefinition] = [
        CacheDefinition(name: "pip", path: Constants.pipCachePath, clearCommand: "pip cache purge", checkCommand: "which pip"),
        CacheDefinition(name: "uv", path: Constants.uvCachePath, clearCommand: "uv cache clean", checkCommand: "which uv"),
        CacheDefinition(name: "npm", path: Constants.npmCachePath, clearCommand: "npm cache clean --force", checkCommand: "which npm"),
        CacheDefinition(name: "Homebrew", path: Constants.homebrewCachePath, clearCommand: "brew cleanup", checkCommand: "which brew"),
        CacheDefinition(name: "pnpm", path: Constants.pnpmStorePath, clearCommand: "pnpm store prune", isFullClearSafe: false, specialNote: "pnpm uses hard links — node_modules point here. Only prune is safe.", checkCommand: "which pnpm"),
        CacheDefinition(name: "Cargo", path: Constants.cargoRegistryPath, clearCommand: "cargo clean", isFullClearSafe: false, specialNote: "Per-project only. Removing registry slows builds.", checkCommand: "which cargo"),
        CacheDefinition(name: "Maven", path: Constants.mavenCachePath, clearCommand: "rm -rf ~/.m2/repository", isFullClearSafe: false, specialNote: "Manual management recommended.", checkCommand: "which mvn"),
        CacheDefinition(name: "Gradle", path: Constants.gradleCachePath, clearCommand: "rm -rf ~/.gradle/caches", isFullClearSafe: false, specialNote: "Manual management recommended.", checkCommand: "which gradle"),
    ]

    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [PackageCache] {
        var caches: [PackageCache] = []
        for def in cacheDefinitions {
            progressHandler("Checking \(def.name) cache...")
            guard fileManager.fileExists(atPath: def.path) else { continue }
            let size = await sizeCalculator.calculateSize(at: def.path)
            guard size > 0 else { continue }
            var isInstalled = true
            if let checkCmd = def.checkCommand {
                let result = await ShellCommandService.shared.runShell(checkCmd)
                isInstalled = result.succeeded
            }
            caches.append(PackageCache(managerName: def.name, cachePath: def.path, size: size, clearCommand: def.clearCommand, isFullClearSafe: def.isFullClearSafe, specialNote: def.specialNote, isInstalled: isInstalled))
        }
        caches.sort { $0.size > $1.size }
        return caches
    }
}
