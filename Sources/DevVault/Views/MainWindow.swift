import SwiftUI

/// Main application window with NavigationSplitView
struct MainWindow: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        ZStack {
            NavigationSplitView {
                SidebarView()
            } detail: {
                DetailView()
            }
            .navigationSplitViewStyle(.balanced)

            // Toast overlay
            if viewModel.showToast, let message = viewModel.toastMessage {
                VStack {
                    Spacer()
                    ToastView(message: message)
                        .padding(.bottom, DVDesign.Spacing.xxl)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .animation(.spring(response: 0.4), value: viewModel.showToast)
            }
        }
    }
}

/// Switches to the correct detail view based on selected category
struct DetailView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        Group {
            switch viewModel.scanState {
            case .idle:
                WelcomeView()
            case .scanning(let progress):
                ScanProgressView(message: progress)
            case .completed:
                completedView
            case .failed(let error):
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.red)
                    Text("Scan Failed")
                        .font(DVDesign.Typography.title)
                    Text(error)
                        .font(DVDesign.Typography.body)
                        .foregroundColor(DVDesign.Colors.secondaryText)
                }
            }
        }
    }

    @ViewBuilder
    var completedView: some View {
        switch viewModel.selectedCategory {
        case .overview:
            OverviewView()
        case .pythonEnvironments:
            PythonEnvView()
        case .nodeModules:
            NodeModulesView()
        case .packageCaches:
            PackageCacheView()
        case .aiToolCaches:
            AIToolCacheView()
        case .extensionVersions:
            ExtensionView()
        case .libraryCaches:
            LibraryCacheView()
        case .projectScanner:
            ProjectScanView()
        }
    }
}

/// Welcome screen shown before first scan
struct WelcomeView: View {
    @EnvironmentObject var viewModel: AppViewModel

    var body: some View {
        VStack(spacing: DVDesign.Spacing.xl) {
            Spacer()

            Image(systemName: "externaldrive.badge.checkmark")
                .font(.system(size: 64))
                .foregroundStyle(.linearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))

            Text("DevVault")
                .font(.system(size: 40, weight: .bold, design: .rounded))

            Text("See everything. Understand everything. Delete nothing by accident.")
                .font(DVDesign.Typography.body)
                .foregroundColor(DVDesign.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            Button {
                Task { await viewModel.startScan() }
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Scan My Mac")
                }
                .font(DVDesign.Typography.headline)
                .foregroundColor(.white)
                .padding(.horizontal, DVDesign.Spacing.xxl)
                .padding(.vertical, DVDesign.Spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: DVDesign.Radius.md)
                        .fill(.linearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing))
                )
            }
            .buttonStyle(.plain)

            Spacer()

            HStack(spacing: DVDesign.Spacing.lg) {
                FeaturePill(icon: "trash.slash", text: "Never rm -rf")
                FeaturePill(icon: "text.bubble", text: "Explains everything")
                FeaturePill(icon: "arrow.uturn.backward", text: "Uses Trash")
            }
            .padding(.bottom, DVDesign.Spacing.xxl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FeaturePill: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
            Text(text)
                .font(DVDesign.Typography.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.gray.opacity(0.1))
        .clipShape(Capsule())
    }
}

/// Toast notification view
struct ToastView: View {
    let message: String

    var body: some View {
        HStack(spacing: DVDesign.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text(message)
                .font(DVDesign.Typography.body)
        }
        .padding(.horizontal, DVDesign.Spacing.xl)
        .padding(.vertical, DVDesign.Spacing.md)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.2), radius: 10)
    }
}
