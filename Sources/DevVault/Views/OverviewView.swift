import SwiftUI

/// Overview dashboard — landing page after scan
struct OverviewView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DVDesign.Spacing.xl) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Storage Overview")
                            .font(DVDesign.Typography.largeTitle)
                        Text("Here's what DevVault found on your Mac")
                            .font(DVDesign.Typography.body)
                            .foregroundColor(DVDesign.Colors.secondaryText)
                    }
                    Spacer()
                }

                // Machine info card
                MachineInfoCard(total: viewModel.diskTotal, used: viewModel.diskUsed, free: viewModel.diskFree)

                // Category breakdown bar
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    Text("Cleanable Storage by Category")
                        .font(DVDesign.Typography.headline)

                    StorageBar(segments: categorySegments)
                }
                .padding(DVDesign.Spacing.lg)
                .background(RoundedRectangle(cornerRadius: DVDesign.Radius.lg).fill(DVDesign.Colors.cardBackground))

                // Category summary grid
                Text("Categories")
                    .font(DVDesign.Typography.headline)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DVDesign.Spacing.md) {
                    ForEach(ScanCategory.scannable) { category in
                        CategorySummaryCard(
                            category: category,
                            size: viewModel.results.sizeForCategory(category),
                            count: viewModel.results.countForCategory(category)
                        ) {
                            viewModel.selectedCategory = category
                        }
                    }
                }

                // Quick wins
                if !viewModel.quickWins.isEmpty {
                    VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                        HStack {
                            Image(systemName: "bolt.fill")
                                .foregroundColor(.yellow)
                            Text("Quick Wins")
                                .font(DVDesign.Typography.headline)
                            Text("— largest safe-to-delete items")
                                .font(DVDesign.Typography.body)
                                .foregroundColor(DVDesign.Colors.secondaryText)
                        }

                        ForEach(viewModel.quickWins) { win in
                            QuickWinCard(
                                title: win.title, path: win.path, size: win.size,
                                icon: win.icon, color: win.color
                            ) {
                                viewModel.selectedCategory = win.category
                            }
                        }
                    }
                }
            }
            .padding(DVDesign.Spacing.xl)
        }
    }

    var categorySegments: [(label: String, size: Int64, color: Color)] {
        ScanCategory.scannable.compactMap { category in
            let size = viewModel.results.sizeForCategory(category)
            guard size > 0 else { return nil }
            return (label: category.rawValue, size: size, color: category.accentColor)
        }
    }
}

/// Machine info card showing disk usage
struct MachineInfoCard: View {
    let total: Int64
    let used: Int64
    let free: Int64

    var usedFraction: Double {
        total > 0 ? Double(used) / Double(total) : 0
    }

    var body: some View {
        HStack(spacing: DVDesign.Spacing.xl) {
            // Circular progress
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.15), lineWidth: 10)
                    .frame(width: 80, height: 80)
                Circle()
                    .trim(from: 0, to: usedFraction)
                    .stroke(
                        usedFraction > 0.9 ? Color.red : usedFraction > 0.7 ? Color.orange : Color.blue,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                Text("\(Int(usedFraction * 100))%")
                    .font(DVDesign.Typography.headline)
            }

            VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
                Text("Disk Usage")
                    .font(DVDesign.Typography.headline)

                HStack(spacing: DVDesign.Spacing.xl) {
                    VStack(alignment: .leading) {
                        Text("Total").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                        Text(total.shortSize).font(DVDesign.Typography.sizeLabel)
                    }
                    VStack(alignment: .leading) {
                        Text("Used").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                        Text(used.shortSize).font(DVDesign.Typography.sizeLabel)
                    }
                    VStack(alignment: .leading) {
                        Text("Free").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                        Text(free.shortSize).font(DVDesign.Typography.sizeLabel).foregroundColor(.green)
                    }
                }
            }

            Spacer()
        }
        .padding(DVDesign.Spacing.lg)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.lg).fill(DVDesign.Colors.cardBackground))
    }
}

/// Category summary card in the grid
struct CategorySummaryCard: View {
    let category: ScanCategory
    let size: Int64
    let count: Int
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
                    HStack {
                        Image(systemName: category.iconName)
                            .foregroundColor(category.accentColor)
                        Text(category.rawValue)
                            .font(DVDesign.Typography.headline)
                    }

                    Text(category.shortDescription)
                        .font(DVDesign.Typography.caption)
                        .foregroundColor(DVDesign.Colors.tertiaryText)

                    HStack {
                        Text(size.shortSize)
                            .font(DVDesign.Typography.sizeLabel)
                        if count > 0 {
                            Text("· \(count) items")
                                .font(DVDesign.Typography.caption)
                                .foregroundColor(DVDesign.Colors.secondaryText)
                        }
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(DVDesign.Colors.tertiaryText)
            }
            .padding(DVDesign.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: DVDesign.Radius.md)
                    .fill(isHovered ? DVDesign.Colors.surfaceHover : DVDesign.Colors.cardBackground)
            )
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
    }
}
