import Foundation

/// Service for calculating directory sizes on disk
actor DiskSizeCalculator {
    static let shared = DiskSizeCalculator()

    private let fileManager = FileManager.default

    /// Calculate the total size of a directory recursively
    func calculateSize(at path: String) async -> Int64 {
        let url = URL(fileURLWithPath: path)
        return calculateSizeSync(at: url)
    }

    /// Synchronous size calculation (for use within async context)
    private func calculateSizeSync(at url: URL) -> Int64 {
        var totalSize: Int64 = 0

        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.totalFileAllocatedSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles],
            errorHandler: nil
        ) else {
            return 0
        }

        for case let fileURL as URL in enumerator {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.totalFileAllocatedSizeKey, .isDirectoryKey])
                if let isDirectory = resourceValues.isDirectory, !isDirectory,
                   let fileSize = resourceValues.totalFileAllocatedSize {
                    totalSize += Int64(fileSize)
                }
            } catch {
                continue
            }
        }

        return totalSize
    }

    /// Get the size of a file or directory quickly using system APIs
    func quickSize(at path: String) async -> Int64 {
        let url = URL(fileURLWithPath: path)
        do {
            let resourceValues = try url.resourceValues(forKeys: [.totalFileAllocatedSizeKey, .isDirectoryKey])
            if let isDirectory = resourceValues.isDirectory, !isDirectory,
               let fileSize = resourceValues.totalFileAllocatedSize {
                return Int64(fileSize)
            }
            // For directories, do full calculation
            return calculateSizeSync(at: url)
        } catch {
            return 0
        }
    }

    /// Get the modification date of a path
    func modificationDate(at path: String) async -> Date? {
        let url = URL(fileURLWithPath: path)
        do {
            let resourceValues = try url.resourceValues(forKeys: [.contentModificationDateKey])
            return resourceValues.contentModificationDate
        } catch {
            return nil
        }
    }

    /// Get disk space info for the boot volume
    func diskSpaceInfo() async -> (total: Int64, used: Int64, free: Int64)? {
        let url = URL(fileURLWithPath: "/")
        do {
            let resourceValues = try url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
            guard let total = resourceValues.volumeTotalCapacity,
                  let available = resourceValues.volumeAvailableCapacityForImportantUsage else {
                return nil
            }
            let totalBytes = Int64(total)
            let freeBytes = available
            return (totalBytes, totalBytes - freeBytes, freeBytes)
        } catch {
            return nil
        }
    }
}
