import Foundation

/// Formats byte counts into human-readable strings
struct FileSizeFormatter {
    static let shared = FileSizeFormatter()

    private let formatter: ByteCountFormatter = {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        f.countStyle = .file
        return f
    }()

    func format(_ bytes: Int64) -> String {
        formatter.string(fromByteCount: bytes)
    }

    /// Short format: "4.2 GB" instead of "4.2 gigabytes"
    func formatShort(_ bytes: Int64) -> String {
        if bytes < 1024 {
            return "\(bytes) B"
        } else if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", Double(bytes) / 1024.0)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1f MB", Double(bytes) / (1024.0 * 1024.0))
        } else if bytes < 1024 * 1024 * 1024 * 1024 {
            return String(format: "%.1f GB", Double(bytes) / (1024.0 * 1024.0 * 1024.0))
        } else {
            return String(format: "%.1f TB", Double(bytes) / (1024.0 * 1024.0 * 1024.0 * 1024.0))
        }
    }
}

extension Int64 {
    /// Human-readable file size
    var formattedSize: String {
        FileSizeFormatter.shared.format(self)
    }

    var shortSize: String {
        FileSizeFormatter.shared.formatShort(self)
    }
}
