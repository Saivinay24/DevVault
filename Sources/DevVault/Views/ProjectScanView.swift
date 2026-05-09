import SwiftUI

/// Project Scanner detail view
struct ProjectScanView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var rootPath = ""
    @State private var showFolderPicker = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                    // Header
                    VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                        HStack {
                            Image(systemName: ScanCategory.projectScanner.iconName)
                                .font(.title)
                                .foregroundColor(ScanCategory.projectScanner.accentColor)
                            Text("Project Scanner")
                                .font(DVDesign.Typography.largeTitle)
                        }

                        Text("Point DevVault at a folder to analyze all projects inside it.")
                            .font(DVDesign.Typography.body)
                            .foregroundColor(DVDesign.Colors.secondaryText)

                        Divider()
                    }

                    // Folder picker
                    HStack {
                        TextField("Select a folder to scan...", text: $rootPath)
                            .textFieldStyle(.roundedBorder)

                        Button("Browse") {
                            let panel = NSOpenPanel()
                            panel.canChooseDirectories = true
                            panel.canChooseFiles = false
                            panel.allowsMultipleSelection = false
                            panel.message = "Select a folder to scan for projects"
                            if panel.runModal() == .OK, let url = panel.url {
                                rootPath = url.path
                            }
                        }
                        .buttonStyle(.bordered)

                        Button("Scan") {
                            guard !rootPath.isEmpty else { return }
                            Task { await viewModel.scanProjects(rootPath: rootPath) }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(rootPath.isEmpty || viewModel.isScanning)
                    }

                    if !viewModel.results.projects.isEmpty {
                        // Summary
                        HStack(spacing: DVDesign.Spacing.xl) {
                            StatBox(label: "Projects", value: "\(viewModel.results.projects.count)")
                            StatBox(label: "Total Size", value: viewModel.results.projects.reduce(0) { $0 + $1.totalSize }.shortSize)
                            StatBox(label: "Cleanable", value: viewModel.results.projects.reduce(0) { $0 + $1.cleanableSize }.shortSize, color: .green)
                        }
                        .padding(.vertical, DVDesign.Spacing.md)

                        // Project list
                        ForEach(viewModel.results.projects) { project in
                            ProjectRow(project: project)
                        }
                    } else if !viewModel.projectScanRoot.isEmpty {
                        EmptyStateView(icon: "folder.badge.questionmark", message: "No projects found in this folder")
                    }
                }
                .padding(DVDesign.Spacing.xl)
            }
        }
    }
}

struct ProjectRow: View {
    @ObservedObject var project: ProjectEntry
    @State private var isExpanded = false
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
            // Main row
            HStack(spacing: DVDesign.Spacing.md) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .frame(width: 16)
                }
                .buttonStyle(.plain)

                Image(systemName: "folder.fill")
                    .foregroundColor(DVDesign.Colors.forStatus(project.status))
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(project.name).font(DVDesign.Typography.headline)
                    Text(project.path).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText).lineLimit(1).truncationMode(.middle)
                }

                Spacer()

                if project.cleanableSize > 0 {
                    VStack(alignment: .trailing) {
                        Text(project.cleanableSize.shortSize)
                            .font(DVDesign.Typography.caption)
                            .foregroundColor(.green)
                        Text("cleanable")
                            .font(.system(size: 9))
                            .foregroundColor(DVDesign.Colors.tertiaryText)
                    }
                }

                StatusBadge(status: project.status)
                SizeLabel(bytes: project.totalSize)
            }

            // Expanded breakdown
            if isExpanded {
                VStack(alignment: .leading, spacing: DVDesign.Spacing.sm) {
                    StorageBar(segments: breakdownSegments)

                    HStack(spacing: DVDesign.Spacing.xl) {
                        if project.isGitRepo {
                            Label("Git repo", systemImage: "arrow.triangle.branch").font(DVDesign.Typography.caption)
                        }
                        if let commit = project.lastGitCommit {
                            Text("Last commit: \(commit.relativeDescription)").font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
                        }
                    }
                }
                .padding(.leading, 48)
            }
        }
        .padding(DVDesign.Spacing.md)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : DVDesign.Colors.cardBackground))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
        .help(project.explanation)
    }

    var breakdownSegments: [(label: String, size: Int64, color: Color)] {
        var segments: [(label: String, size: Int64, color: Color)] = []
        let b = project.breakdown
        if b.sourceCode > 0 { segments.append(("Source", b.sourceCode, .blue)) }
        if b.venvSize > 0 { segments.append(("venv", b.venvSize, .green)) }
        if b.nodeModulesSize > 0 { segments.append(("node_modules", b.nodeModulesSize, .orange)) }
        if b.gitSize > 0 { segments.append((".git", b.gitSize, .gray)) }
        if b.buildArtifacts > 0 { segments.append(("Build", b.buildArtifacts, .red)) }
        if b.other > 0 { segments.append(("Other", b.other, .purple)) }
        return segments
    }
}

struct StatBox: View {
    let label: String
    let value: String
    var color: Color = DVDesign.Colors.primaryText

    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(DVDesign.Typography.title).foregroundColor(color)
            Text(label).font(DVDesign.Typography.caption).foregroundColor(DVDesign.Colors.tertiaryText)
        }
        .padding(DVDesign.Spacing.lg)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(DVDesign.Colors.cardBackground))
    }
}
