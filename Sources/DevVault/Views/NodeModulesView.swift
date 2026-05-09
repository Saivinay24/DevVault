import SwiftUI

/// Node Modules detail view
struct NodeModulesView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var statusFilter: ItemStatus?
    @State private var searchText = ""

    var filteredItems: [NodeModulesEntry] {
        viewModel.results.nodeModules.filter { entry in
            if let filter = statusFilter, entry.status != filter { return false }
            if !searchText.isEmpty {
                return entry.displayName.localizedCaseInsensitiveContains(searchText) || entry.path.localizedCaseInsensitiveContains(searchText)
            }
            return true
        }
    }

    var statusCounts: [ItemStatus: Int] {
        Dictionary(grouping: viewModel.results.nodeModules, by: \.status).mapValues(\.count)
    }

    var selectedItems: [NodeModulesEntry] { viewModel.results.nodeModules.filter(\.isSelected) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    CategoryHeader(category: .nodeModules, itemCount: viewModel.results.nodeModules.count, totalSize: viewModel.results.sizeForCategory(.nodeModules), statusCounts: statusCounts)

                    HStack {
                        StatusFilterChips(selectedFilter: $statusFilter, availableStatuses: Array(statusCounts.keys.sorted(by: { $0.sortOrder < $1.sortOrder })))
                        Spacer()
                        TextField("Search...", text: $searchText).textFieldStyle(.roundedBorder).frame(width: 200)
                    }

                    ForEach(filteredItems) { entry in
                        NodeModuleRow(entry: entry)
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
                        Task { await viewModel.trashSelectedNodeModules() }
                    }
                }
                .padding(DVDesign.Spacing.lg).background(.ultraThinMaterial)
            }
        }
    }
}

struct NodeModuleRow: View {
    @ObservedObject var entry: NodeModulesEntry
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            Toggle("", isOn: $entry.isSelected).toggleStyle(.checkbox).labelsHidden()
            Image(systemName: "shippingbox.fill").foregroundColor(DVDesign.Colors.forStatus(entry.status)).frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(entry.displayName).font(DVDesign.Typography.headline)
                    if entry.isInsideAIToolFolder, let tool = entry.aiToolName {
                        Text(tool).font(DVDesign.Typography.caption).padding(.horizontal, 6).padding(.vertical, 1).background(Color.pink.opacity(0.1)).clipShape(Capsule())
                    }
                }
                Text(entry.path).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText).lineLimit(1).truncationMode(.middle)
                HStack(spacing: DVDesign.Spacing.md) {
                    if entry.hasPackageJson { Label("package.json", systemImage: "doc.text").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText) }
                    if let lock = entry.lockfileType { Label(lock, systemImage: "lock").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText) }
                }
            }
            Spacer()
            StatusBadge(status: entry.status)
            SizeLabel(bytes: entry.size)
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : Color.clear))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
        .help(entry.explanation)
    }
}
