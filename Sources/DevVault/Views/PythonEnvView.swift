import SwiftUI

/// Python Environments detail view
struct PythonEnvView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var statusFilter: ItemStatus?
    @State private var searchText = ""

    var filteredItems: [PythonEnvironment] {
        viewModel.results.pythonEnvironments.filter { env in
            if let filter = statusFilter, env.status != filter { return false }
            if !searchText.isEmpty {
                return env.displayName.localizedCaseInsensitiveContains(searchText) || env.path.localizedCaseInsensitiveContains(searchText)
            }
            return true
        }
    }

    var statusCounts: [ItemStatus: Int] {
        Dictionary(grouping: viewModel.results.pythonEnvironments, by: \.status).mapValues(\.count)
    }

    var selectedItems: [PythonEnvironment] {
        viewModel.results.pythonEnvironments.filter(\.isSelected)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    CategoryHeader(
                        category: .pythonEnvironments,
                        itemCount: viewModel.results.pythonEnvironments.count,
                        totalSize: viewModel.results.sizeForCategory(.pythonEnvironments),
                        statusCounts: statusCounts
                    )

                    HStack {
                        StatusFilterChips(selectedFilter: $statusFilter, availableStatuses: Array(statusCounts.keys.sorted(by: { $0.sortOrder < $1.sortOrder })))
                        Spacer()
                        TextField("Search...", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                    }

                    ForEach(filteredItems) { env in
                        PythonEnvRow(env: env)
                    }

                    if filteredItems.isEmpty {
                        Text("No Python environments found matching filter")
                            .font(DVDesign.Typography.body)
                            .foregroundColor(DVDesign.Colors.tertiaryText)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, DVDesign.Spacing.xxl)
                    }
                }
                .padding(DVDesign.Spacing.xl)
            }

            // Bottom action bar
            if !selectedItems.isEmpty {
                Divider()
                HStack {
                    Text("Selected: \(selectedItems.count) items · \(selectedItems.reduce(0) { $0 + $1.size }.shortSize)")
                        .font(DVDesign.Typography.body)
                        .foregroundColor(DVDesign.Colors.secondaryText)
                    Spacer()
                    TrashButton(
                        selectedCount: selectedItems.count,
                        selectedSize: selectedItems.reduce(0) { $0 + $1.size }
                    ) {
                        Task { await viewModel.trashSelectedPythonEnvs() }
                    }
                }
                .padding(DVDesign.Spacing.lg)
                .background(.ultraThinMaterial)
            }
        }
    }
}

struct PythonEnvRow: View {
    @ObservedObject var env: PythonEnvironment
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DVDesign.Spacing.md) {
            if env.status != .system {
                Toggle("", isOn: $env.isSelected).toggleStyle(.checkbox).labelsHidden()
            }

            Image(systemName: "tortoise.fill")
                .foregroundColor(DVDesign.Colors.forStatus(env.status))
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(env.displayName).font(DVDesign.Typography.headline)
                    if let version = env.pythonVersion {
                        Text("Python \(version)")
                            .font(DVDesign.Typography.caption)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                Text(env.path).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText).lineLimit(1).truncationMode(.middle)
                HStack(spacing: DVDesign.Spacing.md) {
                    if let manifest = env.manifestType {
                        Label(manifest, systemImage: "doc.text").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText)
                    }
                    if env.isGitRepo {
                        Label("Git", systemImage: "arrow.triangle.branch").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.secondaryText)
                    }
                    if let lastCommit = env.lastGitCommit {
                        Text("Last commit: \(lastCommit.relativeDescription)").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                    }
                }
            }

            Spacer()
            StatusBadge(status: env.status)
            SizeLabel(bytes: env.size)
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : Color.clear))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
        .help(env.explanation)
    }
}
