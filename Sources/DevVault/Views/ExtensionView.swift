import SwiftUI

/// Extension Versions detail view
struct ExtensionView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var grouped: [(key: String, entries: [ExtensionEntry])] {
        let dict = Dictionary(grouping: viewModel.results.extensions, by: \.displayName)
        return dict.map { (key: $0.key, entries: $0.value.sorted { $0.version < $1.version }) }
            .sorted { a, b in
                let aOutdated = a.entries.filter { !$0.isLatest }.reduce(0) { $0 + $1.size }
                let bOutdated = b.entries.filter { !$0.isLatest }.reduce(0) { $0 + $1.size }
                return aOutdated > bOutdated
            }
    }

    var outdatedCount: Int { viewModel.results.extensions.filter { !$0.isLatest }.count }
    var outdatedSize: Int64 { viewModel.results.extensions.filter { !$0.isLatest }.reduce(0) { $0 + $1.size } }
    var selectedItems: [ExtensionEntry] { viewModel.results.extensions.filter(\.isSelected) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    CategoryHeader(category: .extensionVersions, itemCount: viewModel.results.extensions.count, totalSize: viewModel.results.sizeForCategory(.extensionVersions), statusCounts: [:])

                    if outdatedCount > 0 {
                        HStack {
                            Image(systemName: "exclamationmark.circle.fill").foregroundColor(.orange)
                            Text("\(outdatedCount) outdated versions found (\(outdatedSize.shortSize))")
                                .font(DVDesign.Typography.body)
                            Spacer()
                            Button("Select All Outdated") {
                                for ext in viewModel.results.extensions where !ext.isLatest { ext.isSelected = true }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(DVDesign.Spacing.md)
                        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(Color.orange.opacity(0.05)))
                    }

                    ForEach(Array(grouped.enumerated()), id: \.offset) { _, group in
                        ExtensionGroupView(extensionName: group.key, entries: group.entries)
                    }

                    if viewModel.results.extensions.isEmpty {
                        EmptyStateView(icon: "puzzlepiece.extension", message: "No editor extensions found")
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
                        Task { await viewModel.trashSelectedExtensions() }
                    }
                }
                .padding(DVDesign.Spacing.lg).background(.ultraThinMaterial)
            }
        }
    }
}

struct ExtensionGroupView: View {
    let extensionName: String
    let entries: [ExtensionEntry]

    var hasOutdated: Bool { entries.contains { !$0.isLatest } }

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
            HStack {
                Image(systemName: "puzzlepiece.extension.fill").foregroundColor(.cyan)
                Text(extensionName).font(DVDesign.Typography.headline)
                Text("(\(entries.first?.editorName ?? ""))").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                if entries.count > 1 {
                    Text("\(entries.count) versions").font(DVDesign.Typography.caption).padding(.horizontal, 6).padding(.vertical, 1).background(Color.orange.opacity(0.1)).clipShape(Capsule())
                }
                Spacer()
            }

            ForEach(entries) { ext in
                ExtensionRow(ext: ext)
            }
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(DVDesign.Colors.cardBackground))
    }
}

struct ExtensionRow: View {
    @ObservedObject var ext: ExtensionEntry

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            if !ext.isLatest {
                Toggle("", isOn: $ext.isSelected).toggleStyle(.checkbox).labelsHidden()
            } else {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.green).frame(width: 16)
            }
            Text("v\(ext.version)").font(DVDesign.Typography.mono)
            if ext.isLatest {
                Text("Current").font(DVDesign.Typography.caption).foregroundColor(.green)
            } else {
                Text("Outdated").font(DVDesign.Typography.caption).foregroundColor(.orange)
            }
            Spacer()
            SizeLabel(bytes: ext.size)
        }
        .padding(.vertical, 4).padding(.leading, DVDesign.Spacing.xl)
        .help(ext.explanation)
    }
}
