import AppKit
import FlydigiCoolerProtocol
import SwiftUI

@MainActor
enum FlydigiAppLifecycle {
    static var reopenMainWindow: (() -> Void)?
}

final class FlydigiAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            FlydigiAppLifecycle.reopenMainWindow?()
        }
        return true
    }
}

@main
struct FlydigiHelperApp: App {
    @NSApplicationDelegateAdaptor(FlydigiAppDelegate.self) private var appDelegate
    @State private var viewModel = CoolerViewModel()

    var body: some Scene {
        Window("FlydigiHelper", id: "main") {
            MainWindowView(viewModel: viewModel)
        }
        .defaultSize(width: 980, height: 680)
        .windowToolbarStyle(.unified)

        MenuBarExtra(
            isInserted: Binding(
                get: { viewModel.showMenuBarExtra },
                set: { isInserted in
                    if !isInserted {
                        viewModel.menuBarStyle = .hidden
                    } else if viewModel.menuBarStyle == .hidden {
                        viewModel.menuBarStyle = .tempAndRPM
                    }
                }
            )
        ) {
            MenuBarContentView(viewModel: viewModel)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: viewModel.isDeviceActive
                      ? (viewModel.state.freezeModeEnabled ? "snowflake" : "fan.fill")
                      : "fan")
                if !viewModel.menuBarTitle.isEmpty {
                    Text(viewModel.menuBarTitle)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
