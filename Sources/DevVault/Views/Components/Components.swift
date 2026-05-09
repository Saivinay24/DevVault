import SwiftUI

/// Status badge pill — Active, Stale, Orphaned, etc.
struct StatusBadge: View {
    let status: ItemStatus

    var body: some View {
        Text(status.displayName)
            .font(DVDesign.Typography.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(DVDesign.Colors.forStatus(status).opacity(0.15))
            .foregroundColor(DVDesign.Colors.forStatus(status))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(DVDesign.Colors.forStatus(status).opacity(0.3), lineWidth: 1))
    }
}

/// Human-readable size label with monospace font
struct SizeLabel: View {
    let bytes: Int64
    var style: Font = DVDesign.Typography.sizeLabel

    var body: some View {
        Text(bytes.shortSize)
            .font(style)
            .foregroundColor(DVDesign.Colors.secondaryText)
    }
}

/// Reusable row for scannable items with checkbox, name, status, size
struct ItemRow<T: ObservableObject & Identifiable>: View {
    @ObservedObject var item: T
    let displayName: String
    let path: String
    let size: Int64
    let status: ItemStatus
    let explanation: String
    @Binding var isSelected: Bool
    let icon: String

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            // Checkbox
            if status.isSelectable {
                Toggle("", isOn: $isSelected)
                    .toggleStyle(.checkbox)
                    .labelsHidden()
            } else {
                Image(systemName: "lock.fill")
                    .foregroundColor(DVDesign.Colors.systemGray)
                    .frame(width: 16)
            }

            // Icon
            Image(systemName: icon)
                .foregroundColor(DVDesign.Colors.forStatus(status))
                .frame(width: 20)

            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(DVDesign.Typography.headline)
                    .foregroundColor(DVDesign.Colors.primaryText)

                Text(path)
                    .font(DVDesign.Typography.mono)
                    .foregroundColor(DVDesign.Colors.tertiaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            StatusBadge(status: status)

            SizeLabel(bytes: size)
        }
        .padding(DVDesign.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DVDesign.Radius.md)
                .fill(isHovered ? DVDesign.Colors.surfaceHover : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .popover(isPresented: Binding(
            get: { isHovered },
            set: { _ in }
        )) {
            ExplanationTooltip(text: explanation, status: status)
        }
        .opacity(status.isSelectable ? 1.0 : 0.5)
    }
}

/// Explanation tooltip shown on hover
struct ExplanationTooltip: View {
    let text: String
    let status: ItemStatus

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
            HStack {
                Image(systemName: status == .warning || status == .noManifest ? "exclamationmark.triangle.fill" : "info.circle.fill")
                    .foregroundColor(DVDesign.Colors.forStatus(status))
                Text(status == .system ? "System Protected" : "Why it's safe")
                    .font(DVDesign.Typography.caption)
                    .foregroundColor(DVDesign.Colors.secondaryText)
            }
            Text(text)
                .font(DVDesign.Typography.body)
                .foregroundColor(DVDesign.Colors.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DVDesign.Spacing.lg)
        .frame(maxWidth: 350)
    }
}

/// Horizontal storage bar showing category breakdown
struct StorageBar: View {
    let segments: [(label: String, size: Int64, color: Color)]

    var totalSize: Int64 {
        segments.reduce(0) { $0 + $1.size }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
            GeometryReader { geometry in
                HStack(spacing: 2) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                        let fraction = totalSize > 0 ? CGFloat(segment.size) / CGFloat(totalSize) : 0
                        RoundedRectangle(cornerRadius: 3)
                            .fill(segment.color)
                            .frame(width: max(2, geometry.size.width * fraction))
                    }
                }
            }
            .frame(height: 12)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.gray.opacity(0.1)))

            // Legend
            HStack(spacing: DVDesign.Spacing.lg) {
                ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                    HStack(spacing: 4) {
                        Circle().fill(segment.color).frame(width: 8, height: 8)
                        Text(segment.label).font(DVDesign.Typography.caption)
                        Text(segment.size.shortSize).font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText)
                    }
                }
            }
        }
    }
}

/// Scan progress indicator
struct ScanProgressView: View {
    let message: String

    var body: some View {
        VStack(spacing: DVDesign.Spacing.lg) {
            ProgressView()
                .scaleEffect(1.5)
                .padding()
            Text(message)
                .font(DVDesign.Typography.body)
                .foregroundColor(DVDesign.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// "Move to Trash" action button
struct TrashButton: View {
    let selectedCount: Int
    let selectedSize: Int64
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DVDesign.Spacing.sm) {
                Image(systemName: "trash")
                Text("Move to Trash")
                if selectedCount > 0 {
                    Text("(\(selectedCount) items · \(selectedSize.shortSize))")
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .font(DVDesign.Typography.headline)
            .foregroundColor(.white)
            .padding(.horizontal, DVDesign.Spacing.xl)
            .padding(.vertical, DVDesign.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: DVDesign.Radius.md)
                    .fill(selectedCount > 0 ? Color.red : Color.gray)
            )
        }
        .buttonStyle(.plain)
        .disabled(selectedCount == 0)
    }
}

/// Quick win card for the overview
struct QuickWinCard: View {
    let title: String
    let path: String
    let size: Int64
    let icon: String
    let color: Color
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DVDesign.Typography.headline)
                Text(path)
                    .font(DVDesign.Typography.mono)
                    .foregroundColor(DVDesign.Colors.tertiaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            SizeLabel(bytes: size, style: DVDesign.Typography.title)

            Button(action: action) {
                Image(systemName: "trash.circle.fill")
                    .font(.title2)
                    .foregroundColor(.red.opacity(0.8))
            }
            .buttonStyle(.plain)
        }
        .padding(DVDesign.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: DVDesign.Radius.md)
                .fill(isHovered ? DVDesign.Colors.surfaceHover : DVDesign.Colors.cardBackground)
                .shadow(color: DVDesign.Shadow.card, radius: isHovered ? 6 : 3)
        )
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
    }
}

/// Category header used at top of each detail view
struct CategoryHeader: View {
    let category: ScanCategory
    let itemCount: Int
    let totalSize: Int64
    let statusCounts: [ItemStatus: Int]

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
            HStack {
                Image(systemName: category.iconName)
                    .font(.title)
                    .foregroundColor(category.accentColor)
                Text(category.rawValue)
                    .font(DVDesign.Typography.largeTitle)
            }

            HStack(spacing: DVDesign.Spacing.lg) {
                Text("Found \(itemCount) items")
                    .foregroundColor(DVDesign.Colors.secondaryText)
                Text("·")
                    .foregroundColor(DVDesign.Colors.tertiaryText)
                Text("\(totalSize.shortSize) total")
                    .foregroundColor(DVDesign.Colors.secondaryText)
            }
            .font(DVDesign.Typography.body)

            if !statusCounts.isEmpty {
                HStack(spacing: DVDesign.Spacing.md) {
                    ForEach(Array(statusCounts.sorted(by: { $0.key.sortOrder < $1.key.sortOrder })), id: \.key) { status, count in
                        HStack(spacing: 4) {
                            Circle().fill(DVDesign.Colors.forStatus(status)).frame(width: 8, height: 8)
                            Text("\(count) \(status.displayName.lowercased())")
                                .font(DVDesign.Typography.caption)
                        }
                    }
                }
            }

            Divider()
        }
        .padding(.bottom, DVDesign.Spacing.sm)
    }
}

/// Filter chips for status filtering
struct StatusFilterChips: View {
    @Binding var selectedFilter: ItemStatus?
    let availableStatuses: [ItemStatus]

    var body: some View {
        HStack(spacing: DVDesign.Spacing.sm) {
            FilterChip(label: "All", isSelected: selectedFilter == nil) {
                selectedFilter = nil
            }
            ForEach(availableStatuses) { status in
                FilterChip(label: status.displayName, isSelected: selectedFilter == status, color: DVDesign.Colors.forStatus(status)) {
                    selectedFilter = selectedFilter == status ? nil : status
                }
            }
        }
    }
}

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    var color: Color = .blue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(DVDesign.Typography.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? color.opacity(0.2) : Color.clear)
                .foregroundColor(isSelected ? color : DVDesign.Colors.secondaryText)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(isSelected ? color.opacity(0.5) : Color.gray.opacity(0.3), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
