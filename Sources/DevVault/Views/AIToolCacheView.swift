import SwiftUI

/// AI Tool Caches detail view
struct AIToolCacheView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var typeFilter: AIToolCacheType?

    var filteredItems: [AIToolCache] {
        if let filter = typeFilter {
            return viewModel.results.aiToolCaches.filter { $0.cacheType == filter }
        }
        return viewModel.results.aiToolCaches
    }

    var selectedItems: [AIToolCache] { viewModel.results.aiToolCaches.filter(\.isSelected) }

    var typeCounts: [AIToolCacheType: Int] {
        Dictionary(grouping: viewModel.results.aiToolCaches, by: \.cacheType).mapValues(\.count)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    CategoryHeader(category: .aiToolCaches, itemCount: viewModel.results.aiToolCaches.count, totalSize: viewModel.results.sizeForCategory(.aiToolCaches), statusCounts: [:])

                    // Type filter
                    HStack(spacing: DVDesign.Spacing.sm) {
                        FilterChip(label: "All", isSelected: typeFilter == nil, color: .pink) { typeFilter = nil }
                        ForEach(AIToolCacheType.allCases, id: \.rawValue) { type in
                            if let count = typeCounts[type], count > 0 {
                                FilterChip(label: "\(type.rawValue) (\(count))", isSelected: typeFilter == type, color: .pink) {
                                    typeFilter = typeFilter == type ? nil : type
                                }
                            }
                        }
                    }

                    ForEach(filteredItems) { item in
                        AIToolCacheRow(item: item)
                    }

                    if filteredItems.isEmpty {
                        EmptyStateView(icon: "cpu", message: "No AI tool caches found")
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
                        Task { await viewModel.trashSelectedAICaches() }
                    }
                }
                .padding(DVDesign.Spacing.lg).background(.ultraThinMaterial)
            }
        }
    }
}

struct AIToolCacheRow: View {
    @ObservedObject var item: AIToolCache
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            Toggle("", isOn: $item.isSelected).toggleStyle(.checkbox).labelsHidden()

            Image(systemName: iconForType(item.cacheType)).foregroundColor(.pink).frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayName).font(DVDesign.Typography.headline)
                Text(item.path).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText).lineLimit(1).truncationMode(.middle)
                HStack {
                    Text(item.cacheType.rawValue).font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText)
                    if let lastAccessed = item.lastAccessed {
                        Text("· \(lastAccessed.relativeDescription)").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                    }
                }
            }
            Spacer()
            SizeLabel(bytes: item.size)
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : Color.clear))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
        .help(item.explanation)
    }

    func iconForType(_ type: AIToolCacheType) -> String {
        switch type {
        case .modelWeights: return "brain"
        case .browserRecordings: return "video.fill"
        case .updaterLeftovers: return "arrow.down.circle.fill"
        case .orphanedAppData: return "app.badge.fill"
        }
    }
}
