import Foundation

/// Scans VS Code and Cursor extensions for duplicate versions
actor ExtensionScanner {
    private let fileManager = FileManager.default
    private let sizeCalculator = DiskSizeCalculator.shared

    func scan(progressHandler: @Sendable (String) -> Void = { _ in }) async -> [ExtensionEntry] {
        var entries: [ExtensionEntry] = []
        progressHandler("Scanning editor extensions...")

        let editors: [(name: String, path: String)] = [
            ("VS Code", Constants.vsCodeExtensionsPath),
            ("Cursor", Constants.cursorExtensionsPath),
        ]

        for editor in editors {
            guard fileManager.fileExists(atPath: editor.path) else { continue }
            progressHandler("Scanning \(editor.name) extensions...")
            let editorEntries = await scanExtensionDir(at: editor.path, editorName: editor.name)
            entries += editorEntries
        }

        return entries
    }

    private func scanExtensionDir(at path: String, editorName: String) async -> [ExtensionEntry] {
        guard let contents = try? fileManager.contentsOfDirectory(atPath: path) else { return [] }

        // Parse extension directories: publisher.name-version
        var parsed: [(dir: String, publisher: String, name: String, version: String)] = []
        for dir in contents {
            guard !dir.hasPrefix(".") else { continue }
            if let info = parseExtensionDir(dir) {
                parsed.append((dir, info.publisher, info.name, info.version))
            }
        }

        // Group by publisher.name
        var groups: [String: [(dir: String, publisher: String, name: String, version: String)]] = [:]
        for item in parsed {
            let key = "\(item.publisher).\(item.name)"
            groups[key, default: []].append(item)
        }

        var entries: [ExtensionEntry] = []
        for (_, group) in groups {
            // Sort by version (newest last)
            let sorted = group.sorted { compareVersions($0.version, $1.version) }
            for (index, ext) in sorted.enumerated() {
                let isLatest = index == sorted.count - 1
                let fullPath = "\(path)/\(ext.dir)"
                let size = await sizeCalculator.calculateSize(at: fullPath)
                entries.append(ExtensionEntry(
                    path: fullPath, publisher: ext.publisher, extensionName: ext.name,
                    version: ext.version, size: size, isLatest: isLatest, editorName: editorName
                ))
            }
        }

        // Sort: outdated first, then by size
        entries.sort { !$0.isLatest && $1.isLatest ? true : (!$0.isLatest && !$1.isLatest ? $0.size > $1.size : false) }
        return entries
    }

    private func parseExtensionDir(_ dir: String) -> (publisher: String, name: String, version: String)? {
        // Format: publisher.name-version  e.g. ms-python.python-2024.1.1
        guard let lastDash = dir.lastIndex(of: "-") else { return nil }
        let namepart = String(dir[dir.startIndex..<lastDash])
        let version = String(dir[dir.index(after: lastDash)...])
        guard let firstDot = namepart.firstIndex(of: ".") else { return nil }
        let publisher = String(namepart[namepart.startIndex..<firstDot])
        let name = String(namepart[namepart.index(after: firstDot)...])
        guard !publisher.isEmpty, !name.isEmpty, !version.isEmpty else { return nil }
        return (publisher, name, version)
    }

    private func compareVersions(_ a: String, _ b: String) -> Bool {
        let aParts = a.split(separator: ".").compactMap { Int($0) }
        let bParts = b.split(separator: ".").compactMap { Int($0) }
        let maxLen = max(aParts.count, bParts.count)
        for i in 0..<maxLen {
            let aVal = i < aParts.count ? aParts[i] : 0
            let bVal = i < bParts.count ? bParts[i] : 0
            if aVal != bVal { return aVal < bVal }
        }
        return false
    }
}
