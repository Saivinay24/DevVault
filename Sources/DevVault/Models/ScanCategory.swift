import SwiftUI

/// The seven scan categories defined in the product spec
enum ScanCategory: String, CaseIterable, Identifiable, Codable {
    case overview = "Overview"
    case pythonEnvironments = "Python Environments"
    case nodeModules = "Node Modules"
    case packageCaches = "Package Caches"
    case aiToolCaches = "AI Tool Caches"
    case extensionVersions = "Extension Versions"
    case libraryCaches = "Library Caches"
    case projectScanner = "Project Scanner"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.67percent"
        case .pythonEnvironments: return "tortoise.fill"
        case .nodeModules: return "shippingbox.fill"
        case .packageCaches: return "archivebox.fill"
        case .aiToolCaches: return "cpu.fill"
        case .extensionVersions: return "puzzlepiece.extension.fill"
        case .libraryCaches: return "building.columns.fill"
        case .projectScanner: return "folder.fill.badge.gearshape"
        }
    }

    var accentColor: Color {
        switch self {
        case .overview: return .blue
        case .pythonEnvironments: return .green
        case .nodeModules: return .orange
        case .packageCaches: return .purple
        case .aiToolCaches: return .pink
        case .extensionVersions: return .cyan
        case .libraryCaches: return .yellow
        case .projectScanner: return .indigo
        }
    }

    var shortDescription: String {
        switch self {
        case .overview: return "Full storage overview"
        case .pythonEnvironments: return ".venv and venv folders"
        case .nodeModules: return "node_modules directories"
        case .packageCaches: return "pip, npm, uv, Homebrew caches"
        case .aiToolCaches: return "HuggingFace, Ollama, Gemini, etc."
        case .extensionVersions: return "VS Code & Cursor extensions"
        case .libraryCaches: return "~/Library/Caches breakdown"
        case .projectScanner: return "Scan a project folder"
        }
    }

    /// Categories that are actual scan targets (not overview)
    static var scannable: [ScanCategory] {
        allCases.filter { $0 != .overview }
    }
}
