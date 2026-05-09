import SwiftUI

/// Library Caches Audit detail view
struct LibraryCacheView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var safetyFilter: LibraryCacheSafety?

    var filteredItems: [LibraryCacheEntry] {
        if let filter = safetyFilter {
            return viewModel.results.libraryCaches.filter { $0.safety == filter }
        }
        return viewModel.results.libraryCaches
    }

    var safetyCounts: [LibraryCacheSafety: (count: Int, size: Int64)] {
        var result: [LibraryCacheSafety: (count: Int, size: Int64)] = [:]
        for entry in viewModel.results.libraryCaches {
            let existing = result[entry.safety] ?? (0, 0)
            result[entry.safety] = (existing.count + 1, existing.size + entry.size)
        }
        return result
    }

    var selectedItems: [LibraryCacheEntry] { viewModel.results.libraryCaches.filter(\.isSelected) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    CategoryHeader(category: .libraryCaches, itemCount: viewModel.results.libraryCaches.count, totalSize: viewModel.results.sizeForCategory(.libraryCaches), statusCounts: [:])

                    // Safety filter
                    HStack(spacing: DVDesign.Spacing.sm) {
                        FilterChip(label: "All", isSelected: safetyFilter == nil) { safetyFilter = nil }
                        if let safe = safetyCounts[.safeToDelete] {
                            FilterChip(label: "Safe (\(safe.count))", isSelected: safetyFilter == .safeToDelete, color: .green) {
                                safetyFilter = safetyFilter == .safeToDelete ? nil : .safeToDelete
                            }
                        }
                        if let app = safetyCounts[.appData] {
                            FilterChip(label: "App Data (\(app.count))", isSelected: safetyFilter == .appData, color: .orange) {
                                safetyFilter = safetyFilter == .appData ? nil : .appData
                            }
                        }
                        if let sys = safetyCounts[.system] {
                            FilterChip(label: "System (\(sys.count))", isSelected: safetyFilter == .system, color: .gray) {
                                safetyFilter = safetyFilter == .system ? nil : .system
                            }
                        }
                    }

                    ForEach(filteredItems) { entry in
                        LibraryCacheRow(entry: entry)
                    }

                    if filteredItems.isEmpty {
                        EmptyStateView(icon: "building.columns", message: "No library caches found")
                    }
                }
                .padding(DVDesign.Spacing.xl)
            }

            if !selectedItems.isEmpty {
                Divider()
                HStack {
                    Text("Selected: \(selectedItems.count) items · \(selectedItems.reduce(0) { $0 + $1.size }.shortSize)")
                        .font(DVDesign.Typography.body).foregroundColor(DVDesign.Colors.secondaryText)
                    Spacer()
                    TrashButton(selectedCount: selectedItems.count, selectedSize: selectedItems.reduce(0) { $0 + $1.size }) {
                        Task { await viewModel.trashSelectedLibraryCaches() }
                    }
                }
                .padding(DVDesign.Spacing.lg).background(.ultraThinMaterial)
            }
        }
    }
}

struct LibraryCacheRow: View {
    @ObservedObject var entry: LibraryCacheEntry
    @State private var isHovered = false

    var safetyIcon: String {
        switch entry.safety {
        case .safeToDelete: return "checkmark.shield.fill"
        case .appData: return "app.fill"
        case .system: return "lock.shield.fill"
        }
    }

    var safetyColor: Color {
        switch entry.safety {
        case .safeToDelete: return .green
        case .appData: return .orange
        case .system: return .gray
        }
    }

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            if entry.status.isSelectable {
                Toggle("", isOn: $entry.isSelected).toggleStyle(.checkbox).labelsHidden()
            } else {
                Image(systemName: "lock.fill").foregroundColor(.gray.opacity(0.5)).frame(width: 16)
            }

            Image(systemName: safetyIcon).foregroundColor(safetyColor).frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName).font(DVDesign.Typography.headline)
                Text(entry.folderName).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText)
            }
            Spacer()

            Text(entry.safety.rawValue)
                .font(DVDesign.Typography.caption)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(safetyColor.opacity(0.1))
                .foregroundColor(safetyColor)
                .clipShape(Capsule())

            SizeLabel(bytes: entry.size)
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : Color.clear))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
        .opacity(entry.status.isSelectable ? 1.0 : 0.5)
        .help(entry.explanation)
    }
}
