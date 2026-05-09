import Foundation

/// Scan result container for all categories
struct ScanResults: @unchecked Sendable {
    var pythonEnvironments: [PythonEnvironment] = []
    var nodeModules: [NodeModulesEntry] = []
    var packageCaches: [PackageCache] = []
    var aiToolCaches: [AIToolCache] = []
    var extensions: [ExtensionEntry] = []
    var libraryCaches: [LibraryCacheEntry] = []
    var projects: [ProjectEntry] = []

    var totalCleanableSize: Int64 {
        let pythonSize = pythonEnvironments.filter { $0.status != .active }.reduce(0) { $0 + $1.size }
        let nodeSize = nodeModules.filter { $0.status != .active }.reduce(0) { $0 + $1.size }
        let cacheSize = packageCaches.filter { $0.isFullClearSafe }.reduce(0) { $0 + $1.size }
        let aiSize = aiToolCaches.reduce(0) { $0 + $1.size }
        let extSize = extensions.filter { !$0.isLatest }.reduce(0) { $0 + $1.size }
        let libSize = libraryCaches.filter { $0.safety == .safeToDelete }.reduce(0) { $0 + $1.size }
        return pythonSize + nodeSize + cacheSize + aiSize + extSize + libSize
    }

    func sizeForCategory(_ category: ScanCategory) -> Int64 {
        switch category {
        case .overview: return totalCleanableSize
        case .pythonEnvironments: return pythonEnvironments.reduce(0) { $0 + $1.size }
        case .nodeModules: return nodeModules.reduce(0) { $0 + $1.size }
        case .packageCaches: return packageCaches.reduce(0) { $0 + $1.size }
        case .aiToolCaches: return aiToolCaches.reduce(0) { $0 + $1.size }
        case .extensionVersions: return extensions.reduce(0) { $0 + $1.size }
        case .libraryCaches: return libraryCaches.reduce(0) { $0 + $1.size }
        case .projectScanner: return projects.reduce(0) { $0 + $1.totalSize }
        }
    }

    func countForCategory(_ category: ScanCategory) -> Int {
        switch category {
        case .overview: return 0
        case .pythonEnvironments: return pythonEnvironments.count
        case .nodeModules: return nodeModules.count
        case .packageCaches: return packageCaches.count
        case .aiToolCaches: return aiToolCaches.count
        case .extensionVersions: return extensions.count
        case .libraryCaches: return libraryCaches.count
        case .projectScanner: return projects.count
        }
    }
}

/// Orchestrates all scanners and reports progress
actor ScanCoordinator {
    enum ScanState: Sendable {
        case idle
        case scanning(progress: String)
        case completed
        case failed(String)
    }

    private let pythonScanner = PythonEnvScanner()
    private let nodeScanner = NodeModulesScanner()
    private let cacheScanner = PackageCacheScanner()
    private let aiScanner = AIToolCacheScanner()
    private let extensionScanner = ExtensionScanner()
    private let libraryScanner = LibraryCacheScanner()
    private let projectScanner = ProjectScanner()

    /// Run all scanners concurrently
    func scanAll(progressHandler: @Sendable (String) -> Void = { _ in }) async -> ScanResults {
        var results = ScanResults()

        // Run independent scanners concurrently
        async let pythonTask = pythonScanner.scan(progressHandler: progressHandler)
        async let nodeTask = nodeScanner.scan(progressHandler: progressHandler)
        async let cacheTask = cacheScanner.scan(progressHandler: progressHandler)
        async let aiTask = aiScanner.scan(progressHandler: progressHandler)
        async let extTask = extensionScanner.scan(progressHandler: progressHandler)
        async let libTask = libraryScanner.scan(progressHandler: progressHandler)

        results.pythonEnvironments = await pythonTask
        results.nodeModules = await nodeTask
        results.packageCaches = await cacheTask
        results.aiToolCaches = await aiTask
        results.extensions = await extTask
        results.libraryCaches = await libTask

        return results
    }

    /// Run the project scanner for a specific root path
    func scanProjects(rootPath: String, progressHandler: @Sendable (String) -> Void = { _ in }) async -> [ProjectEntry] {
        await projectScanner.scan(rootPath: rootPath, progressHandler: progressHandler)
    }
}
