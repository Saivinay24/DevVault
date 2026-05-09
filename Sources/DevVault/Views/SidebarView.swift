import SwiftUI

/// Sidebar showing all 7 categories with sizes
struct SidebarView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        VStack(spacing: 0) {
            // App header
            HStack {
                Image(systemName: "externaldrive.badge.checkmark")
                    .foregroundStyle(.linearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                Text("DEVVAULT")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(2)
                    .foregroundColor(DVDesign.Colors.secondaryText)
            }
            .padding(.vertical, DVDesign.Spacing.lg)

            Divider()

            // Category list
            List(selection: $viewModel.selectedCategory) {
                // Overview
                SidebarRow(category: .overview, size: viewModel.results.totalCleanableSize, count: nil)
                    .tag(ScanCategory.overview)

                Section {
                    ForEach(ScanCategory.scannable) { category in
                        SidebarRow(
                            category: category,
                            size: viewModel.results.sizeForCategory(category),
                            count: viewModel.results.countForCategory(category)
                        )
                        .tag(category)
                    }
                } header: {
                    Text("Categories")
                        .font(DVDesign.Typography.caption)
                        .foregroundColor(DVDesign.Colors.tertiaryText)
                }
            }
            .listStyle(.sidebar)

            Divider()

            // Bottom area
            VStack(spacing: DVDesign.Spacing.sm) {
                if case .completed = viewModel.scanState {
                    HStack {
                        Text("Cleanable:")
                            .font(DVDesign.Typography.caption)
                            .foregroundColor(DVDesign.Colors.secondaryText)
                        Spacer()
                        Text(viewModel.results.totalCleanableSize.shortSize)
                            .font(DVDesign.Typography.sizeLabel)
                            .foregroundColor(.green)
                    }
                }

                if let lastScan = viewModel.lastScanDate {
                    Text("Scanned \(lastScan.relativeDescription)")
                        .font(DVDesign.Typography.caption)
                        .foregroundColor(DVDesign.Colors.tertiaryText)
                }

                Button {
                    Task { await viewModel.startScan() }
                } label: {
                    HStack {
                        Image(systemName: viewModel.isScanning ? "progress.indicator" : "arrow.clockwise")
                        Text(viewModel.isScanning ? "Scanning..." : (viewModel.lastScanDate != nil ? "Rescan" : "Scan"))
                    }
                    .font(DVDesign.Typography.body)
                    .frame(maxWidth: .infinity)
                }
                .disabled(viewModel.isScanning)
            }
            .padding(DVDesign.Spacing.lg)
        }
        .frame(minWidth: 200, idealWidth: 220)
    }
}

/// Single row in the sidebar
struct SidebarRow: View {
    let category: ScanCategory
    let size: Int64
    let count: Int?

    var body: some View {
        HStack(spacing: DVDesign.Spacing.sm) {
            Image(systemName: category.iconName)
                .foregroundColor(category.accentColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 1) {
                Text(category == .overview ? "Overview" : shortName)
                    .font(DVDesign.Typography.body)
                    .lineLimit(1)

                if let count = count, count > 0 {
                    Text("\(count) items")
                        .font(DVDesign.Typography.caption)
                        .foregroundColor(DVDesign.Colors.tertiaryText)
                }
            }

            Spacer()

            if size > 0 {
                Text(size.shortSize)
                    .font(DVDesign.Typography.caption)
                    .foregroundColor(DVDesign.Colors.secondaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.gray.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 2)
    }

    var shortName: String {
        switch category {
        case .pythonEnvironments: return "Python Envs"
        case .nodeModules: return "Node Modules"
        case .packageCaches: return "Pkg Caches"
        case .aiToolCaches: return "AI Caches"
        case .extensionVersions: return "Extensions"
        case .libraryCaches: return "Library"
        case .projectScanner: return "Projects"
        case .overview: return "Overview"
        }
    }
}
