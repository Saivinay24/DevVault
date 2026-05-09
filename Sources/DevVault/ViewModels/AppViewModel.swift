import SwiftUI

/// Top-level app state
@MainActor
final class AppViewModel: ObservableObject {
    enum ScanState {
        case idle
        case scanning(String)
        case completed
        case failed(String)
    }

    @Published var selectedCategory: ScanCategory = .overview
    @Published var scanState: ScanState = .idle
    @Published var results = ScanResults()
    @Published var lastScanDate: Date?
    @Published var toastMessage: String?
    @Published var showToast = false

    // Disk info
    @Published var diskTotal: Int64 = 0
    @Published var diskUsed: Int64 = 0
    @Published var diskFree: Int64 = 0

    // Project scanner
    @Published var projectScanRoot: String = ""

    private let coordinator = ScanCoordinator()

    var isScanning: Bool {
        if case .scanning = scanState { return true }
        return false
    }

    var scanProgress: String {
        if case .scanning(let msg) = scanState { return msg }
        return ""
    }

    // MARK: - Scan

    func startScan() async {
        scanState = .scanning("Starting scan...")

        // Get disk info
        if let info = await DiskSizeCalculator.shared.diskSpaceInfo() {
            diskTotal = info.total
            diskUsed = info.used
            diskFree = info.free
        }

        let scanResults = await coordinator.scanAll { [weak self] progress in
            Task { @MainActor in
                self?.scanState = .scanning(progress)
            }
        }

        results = scanResults
        lastScanDate = Date()
        scanState = .completed
    }

    func scanProjects(rootPath: String) async {
        projectScanRoot = rootPath
        scanState = .scanning("Scanning projects...")

        let projects = await coordinator.scanProjects(rootPath: rootPath) { [weak self] progress in
            Task { @MainActor in
                self?.scanState = .scanning(progress)
            }
        }

        results.projects = projects
        scanState = .completed
    }

    // MARK: - Selection helpers

    func selectedPythonEnvs() -> [PythonEnvironment] {
        results.pythonEnvironments.filter { $0.isSelected }
    }

    func selectedNodeModules() -> [NodeModulesEntry] {
        results.nodeModules.filter { $0.isSelected }
    }

    func selectedExtensions() -> [ExtensionEntry] {
        results.extensions.filter { $0.isSelected }
    }

    func selectedLibraryCaches() -> [LibraryCacheEntry] {
        results.libraryCaches.filter { $0.isSelected }
    }

    func selectedAIToolCaches() -> [AIToolCache] {
        results.aiToolCaches.filter { $0.isSelected }
    }

    // MARK: - Trash actions

    func trashSelectedPythonEnvs() async {
        let selected = selectedPythonEnvs()
        let paths = selected.map(\.path)
        let trashResults = await TrashService.shared.moveToTrash(paths: paths)
        let successCount = trashResults.filter(\.success).count
        let totalSize = selected.reduce(0) { $0 + $1.size }
        showToastMessage("\(successCount) items moved to Trash · \(totalSize.shortSize)")
        // Remove trashed items from results
        let trashedPaths = Set(trashResults.filter(\.success).map(\.path))
        results.pythonEnvironments.removeAll { trashedPaths.contains($0.path) }
    }

    func trashSelectedNodeModules() async {
        let selected = selectedNodeModules()
        let paths = selected.map(\.path)
        let trashResults = await TrashService.shared.moveToTrash(paths: paths)
        let successCount = trashResults.filter(\.success).count
        let totalSize = selected.reduce(0) { $0 + $1.size }
        showToastMessage("\(successCount) items moved to Trash · \(totalSize.shortSize)")
        let trashedPaths = Set(trashResults.filter(\.success).map(\.path))
        results.nodeModules.removeAll { trashedPaths.contains($0.path) }
    }

    func trashSelectedExtensions() async {
        let selected = selectedExtensions()
        let paths = selected.map(\.path)
        let trashResults = await TrashService.shared.moveToTrash(paths: paths)
        let successCount = trashResults.filter(\.success).count
        let totalSize = selected.reduce(0) { $0 + $1.size }
        showToastMessage("\(successCount) items moved to Trash · \(totalSize.shortSize)")
        let trashedPaths = Set(trashResults.filter(\.success).map(\.path))
        results.extensions.removeAll { trashedPaths.contains($0.path) }
    }

    func trashSelectedAICaches() async {
        let selected = selectedAIToolCaches()
        let paths = selected.map(\.path)
        let trashResults = await TrashService.shared.moveToTrash(paths: paths)
        let successCount = trashResults.filter(\.success).count
        let totalSize = selected.reduce(0) { $0 + $1.size }
        showToastMessage("\(successCount) items moved to Trash · \(totalSize.shortSize)")
        let trashedPaths = Set(trashResults.filter(\.success).map(\.path))
        results.aiToolCaches.removeAll { trashedPaths.contains($0.path) }
    }

    func trashSelectedLibraryCaches() async {
        let selected = selectedLibraryCaches()
        let paths = selected.map(\.path)
        let trashResults = await TrashService.shared.moveToTrash(paths: paths)
        let successCount = trashResults.filter(\.success).count
        let totalSize = selected.reduce(0) { $0 + $1.size }
        showToastMessage("\(successCount) items moved to Trash · \(totalSize.shortSize)")
        let trashedPaths = Set(trashResults.filter(\.success).map(\.path))
        results.libraryCaches.removeAll { trashedPaths.contains($0.path) }
    }

    func clearCache(_ cache: PackageCache) async {
        let result = await TrashService.shared.runClearCommand(cache.clearCommand)
        if result.succeeded {
            showToastMessage("\(cache.managerName) cache cleared successfully")
        } else {
            showToastMessage("Failed to clear \(cache.managerName) cache: \(result.error)")
        }
    }

    // MARK: - Toast

    func showToastMessage(_ message: String) {
        toastMessage = message
        showToast = true
        Task {
            try? await Task.sleep(for: .seconds(4))
            showToast = false
        }
    }

    // MARK: - Quick wins

    struct QuickWin: Identifiable {
        let id = UUID()
        let title: String
        let path: String
        let size: Int64
        let icon: String
        let color: Color
        let category: ScanCategory
    }

    var quickWins: [QuickWin] {
        var wins: [QuickWin] = []

        for env in results.pythonEnvironments where env.status == .orphaned || env.status == .stale {
            wins.append(QuickWin(title: env.displayName, path: env.path, size: env.size, icon: "tortoise.fill", color: DVDesign.Colors.python, category: .pythonEnvironments))
        }
        for node in results.nodeModules where node.status == .orphaned || node.status == .stale {
            wins.append(QuickWin(title: node.displayName, path: node.path, size: node.size, icon: "shippingbox.fill", color: DVDesign.Colors.node, category: .nodeModules))
        }
        for cache in results.packageCaches where cache.isFullClearSafe {
            wins.append(QuickWin(title: "\(cache.managerName) cache", path: cache.cachePath, size: cache.size, icon: "archivebox.fill", color: DVDesign.Colors.cache, category: .packageCaches))
        }
        for ai in results.aiToolCaches {
            wins.append(QuickWin(title: ai.displayName, path: ai.path, size: ai.size, icon: "cpu.fill", color: DVDesign.Colors.ai, category: .aiToolCaches))
        }

        wins.sort { $0.size > $1.size }
        return Array(wins.prefix(5))
    }
}
