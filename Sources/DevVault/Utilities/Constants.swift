import Foundation

/// Centralized constants for known paths and patterns
enum Constants {
    // MARK: - Home directory
    static let homeDir = FileManager.default.homeDirectoryForCurrentUser.path

    // MARK: - Python environment names
    static let pythonVenvNames = [".venv", "venv"]

    // MARK: - Node module markers
    static let nodeModulesName = "node_modules"

    // MARK: - AI tool scratch folders (items inside these are likely disposable)
    static let aiToolScratchPatterns = [".gemini", ".cursor", ".claude", ".codex"]

    // MARK: - Package cache locations
    static let pipCachePath = "\(homeDir)/Library/Caches/pip"
    static let uvCachePath = "\(homeDir)/.cache/uv"
    static let npmCachePath = "\(homeDir)/.npm"
    static let homebrewCachePath = "\(homeDir)/Library/Caches/Homebrew/downloads"
    static let pnpmStorePath = "\(homeDir)/Library/pnpm/store"
    static let cargoRegistryPath = "\(homeDir)/.cargo/registry"
    static let mavenCachePath = "\(homeDir)/.m2"
    static let gradleCachePath = "\(homeDir)/.gradle"

    // MARK: - AI tool cache locations
    static let huggingfaceCachePath = "\(homeDir)/.cache/huggingface/hub"
    static let whisperCachePath = "\(homeDir)/.cache/whisper"
    static let clipCachePath = "\(homeDir)/.cache/clip"
    static let ollamaModelsPath = "\(homeDir)/.ollama/models"
    static let torchHubPath = "\(homeDir)/.cache/torch/hub"

    // MARK: - Browser recordings and screenshots
    static let geminiBrowserRecordingsPath = "\(homeDir)/.gemini/antigravity/browser_recordings"
    static let geminiTempMediaPattern = "tempmediaStorage"

    // MARK: - Updater leftovers patterns
    static let shipItCachePattern = "ShipIt"
    static let cursorCachePrefix = "com.todesktop"
    static let claudeDesktopBundleId = "com.anthropic.claude"

    // MARK: - Extension paths
    static let vsCodeExtensionsPath = "\(homeDir)/.vscode/extensions"
    static let cursorExtensionsPath = "\(homeDir)/.cursor/extensions"

    // MARK: - Library paths
    static let libraryCachesPath = "\(homeDir)/Library/Caches"
    static let libraryAppSupportPath = "\(homeDir)/Library/Application Support"
    static let applicationsPath = "/Applications"

    // MARK: - System cache prefixes (never touch)
    static let systemCachePrefixes = [
        "com.apple.",
        "CloudKit",
        "FamilyControls",
        "GeoServices",
    ]

    // MARK: - Stale threshold
    static let staleDaysThreshold = 60

    // MARK: - Directories to skip during scans
    static let skipDirectories: Set<String> = [
        ".Trash",
        "Library",
        ".Spotlight-V100",
        ".fseventsd",
        ".DocumentRevisions-V100",
    ]

    // MARK: - Build artifact patterns
    static let buildArtifactNames: Set<String> = [
        "build",
        "dist",
        ".build",
        "target",
        "__pycache__",
        ".next",
        ".nuxt",
        "out",
        ".output",
    ]

    // MARK: - Lockfile names
    static let lockfileNames: Set<String> = [
        "package-lock.json",
        "pnpm-lock.yaml",
        "yarn.lock",
        "bun.lockb",
    ]
}
