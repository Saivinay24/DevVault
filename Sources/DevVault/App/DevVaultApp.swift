import SwiftUI
import AppKit

@main
struct DevVaultApp: App {
    @StateObject private var viewModel = AppViewModel()

    init() {
        // When running via `swift run`, the process is a plain executable
        // without an app bundle. macOS treats it as a background process
        // and never shows windows. This forces it to behave as a GUI app.
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            MainWindow()
                .environmentObject(viewModel)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1100, height: 750)
    }
}
