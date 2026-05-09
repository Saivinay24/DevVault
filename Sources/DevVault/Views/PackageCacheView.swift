import SwiftUI

/// Package Manager Caches detail view
struct PackageCacheView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
                CategoryHeader(
                    category: .packageCaches,
                    itemCount: viewModel.results.packageCaches.count,
                    totalSize: viewModel.results.sizeForCategory(.packageCaches),
                    statusCounts: [:]
                )

                ForEach(viewModel.results.packageCaches) { cache in
                    PackageCacheRow(cache: cache) {
                        Task { await viewModel.clearCache(cache) }
                    }
                }

                if viewModel.results.packageCaches.isEmpty {
                    EmptyStateView(icon: "archivebox", message: "No package manager caches found")
                }
            }
            .padding(DVDesign.Spacing.xl)
        }
    }
}

struct PackageCacheRow: View {
    @ObservedObject var cache: PackageCache
    let onClear: () -> Void
    @State private var isHovered = false
    @State private var showConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: DVDesign.Spacing.md) {
            HStack(spacing: DVDesign.Spacing.md) {
                Image(systemName: iconForManager(cache.managerName))
                    .font(.title2)
                    .foregroundColor(cache.isFullClearSafe ? .purple : .orange)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(cache.managerName).font(DVDesign.Typography.headline)
                        if !cache.isInstalled {
                            Text("Not Installed").font(DVDesign.Typography.caption).padding(.horizontal, 6).padding(.vertical, 1).background(Color.gray.opacity(0.2)).clipShape(Capsule())
                        }
                    }
                    Text(cache.cachePath).font(DVDesign.Typography.mono).foregroundColor(DVDesign.Colors.tertiaryText).lineLimit(1).truncationMode(.middle)
                }

                Spacer()

                SizeLabel(bytes: cache.size, style: DVDesign.Typography.title)

                if cache.isFullClearSafe {
                    Button("Clear") {
                        showConfirm = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                    .confirmationDialog("Clear \(cache.managerName) cache?", isPresented: $showConfirm) {
                        Button("Run: \(cache.clearCommand)", role: .destructive, action: onClear)
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text(cache.explanation)
                    }
                } else {
                    Button("Prune") {
                        showConfirm = true
                    }
                    .buttonStyle(.bordered)
                    .confirmationDialog("Prune \(cache.managerName)?", isPresented: $showConfirm) {
                        Button("Run: \(cache.clearCommand)", role: .destructive, action: onClear)
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text(cache.explanation)
                    }
                }
            }

            // Explanation
            HStack(spacing: DVDesign.Spacing.sm) {
                Image(systemName: cache.isFullClearSafe ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(cache.isFullClearSafe ? .green : .orange)
                    .font(.caption)
                Text(cache.explanation)
                    .font(DVDesign.Typography.caption)
                    .foregroundColor(DVDesign.Colors.secondaryText)
            }
            .padding(.leading, 44)
        }
        .padding(DVDesign.Spacing.lg)
        .background(RoundedRectangle(cornerRadius: DVDesign.Radius.md).fill(isHovered ? DVDesign.Colors.surfaceHover : DVDesign.Colors.cardBackground))
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { isHovered = h } }
    }

    func iconForManager(_ name: String) -> String {
        switch name.lowercased() {
        case "pip", "uv": return "tortoise.fill"
        case "npm", "pnpm": return "shippingbox.fill"
        case "homebrew": return "mug.fill"
        case "cargo": return "hammer.fill"
        case "maven", "gradle": return "building.columns.fill"
        default: return "archivebox.fill"
        }
    }
}

struct EmptyStateView: View {
    let icon: String
    let message: String

    var body: some View {
        VStack(spacing: DVDesign.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(DVDesign.Colors.tertiaryText)
            Text(message)
                .font(DVDesign.Typography.body)
                .foregroundColor(DVDesign.Colors.tertiaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DVDesign.Spacing.xxl)
    }
}
