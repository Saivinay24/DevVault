import SwiftUI

/// DevVault Design System — Colors, Typography, Spacing
enum DVDesign {
    // MARK: - Colors
    enum Colors {
        // Primary palette
        static let background = Color(nsColor: .windowBackgroundColor)
        static let sidebar = Color(nsColor: .controlBackgroundColor)
        static let cardBackground = Color(nsColor: .controlBackgroundColor)
        static let surface = Color(.sRGB, red: 0.15, green: 0.15, blue: 0.17, opacity: 1)
        static let surfaceHover = Color(.sRGB, red: 0.2, green: 0.2, blue: 0.22, opacity: 1)

        // Accent
        static let accent = Color.blue
        static let accentGradient = LinearGradient(
            colors: [Color.blue, Color.purple],
            startPoint: .leading, endPoint: .trailing
        )

        // Status colors
        static let active = Color.green
        static let stale = Color.orange
        static let orphaned = Color.red
        static let noManifest = Color.yellow
        static let safe = Color.mint
        static let warning = Color.red
        static let systemGray = Color.gray.opacity(0.5)

        // Text
        static let primaryText = Color(nsColor: .labelColor)
        static let secondaryText = Color(nsColor: .secondaryLabelColor)
        static let tertiaryText = Color(nsColor: .tertiaryLabelColor)

        // Category colors
        static let python = Color.green
        static let node = Color.orange
        static let cache = Color.purple
        static let ai = Color.pink
        static let extensions = Color.cyan
        static let library = Color.yellow
        static let project = Color.indigo

        static func forStatus(_ status: ItemStatus) -> Color {
            switch status {
            case .active: return active
            case .stale: return stale
            case .orphaned: return orphaned
            case .noManifest: return noManifest
            case .safe: return safe
            case .warning: return warning
            case .system: return systemGray
            }
        }

        static func forCategory(_ category: ScanCategory) -> Color {
            category.accentColor
        }
    }

    // MARK: - Typography
    enum Typography {
        static let largeTitle = Font.system(size: 28, weight: .bold, design: .rounded)
        static let title = Font.system(size: 20, weight: .semibold, design: .rounded)
        static let headline = Font.system(size: 15, weight: .semibold)
        static let body = Font.system(size: 13)
        static let callout = Font.system(size: 12)
        static let caption = Font.system(size: 11, weight: .medium)
        static let mono = Font.system(size: 12, design: .monospaced)
        static let sizeLabel = Font.system(size: 13, weight: .semibold, design: .monospaced)
    }

    // MARK: - Spacing
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: - Corner Radius
    enum Radius {
        static let sm: CGFloat = 6
        static let md: CGFloat = 10
        static let lg: CGFloat = 14
        static let pill: CGFloat = 100
    }

    // MARK: - Shadows
    enum Shadow {
        static let card = Color.black.opacity(0.15)
        static let cardRadius: CGFloat = 8
    }
}
