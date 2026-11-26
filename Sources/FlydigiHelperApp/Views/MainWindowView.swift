import AppKit
import FlydigiCoolerProtocol
import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case dashboard
    case cooling
    case lighting
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "概览监控"
        case .cooling: return "散热调节"
        case .lighting: return "RGB 灯效"
        case .settings: return "定时与保护"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.33percent"
        case .cooling: return "snowflake"
        case .lighting: return "lightbulb.led.fill"
        case .settings: return "gearshape.2.fill"
        }
    }
}

struct MainWindowView: View {
    @Bindable var viewModel: CoolerViewModel
    @Environment(\.openWindow) private var openWindow
    @State private var selectedTab: SidebarTab = .dashboard
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(SidebarTab.allCases, selection: $selectedTab) { tab in
                Label(tab.title, systemImage: tab.systemImage)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .frame(minWidth: 196)
            .navigationSplitViewColumnWidth(196)
            .safeAreaInset(edge: .bottom) {
                sidebarFooter
                    .frame(minWidth: 196)
            }
        } detail: {
            Group {
                switch selectedTab {
                case .dashboard:
                    DashboardView(viewModel: viewModel) { target in
                        selectedTab = target
                    }
                case .cooling:
                    CoolingControlView(viewModel: viewModel)
                case .lighting:
                    LightingControlView(viewModel: viewModel)
                case .settings:
                    SettingsProtectionView(viewModel: viewModel)
                }
            }
            .frame(minWidth: 660, maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationSplitViewStyle(.automatic)
        .tint(accent)
        .frame(minWidth: 940, minHeight: 640)
        .onAppear {
            FlydigiAppLifecycle.reopenMainWindow = {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if viewModel.isDeviceActive {
                    HStack(spacing: 8) {
                        Image(systemName: "thermometer.snowflake")
                            .foregroundStyle(accent)
                        Text("\(viewModel.state.formattedTemperature)°C")
                            .monospacedDigit()
                            .fontWeight(.semibold)
                        if viewModel.state.model.supportsFanRPM {
                            Text("·")
                                .foregroundStyle(.tertiary)
                            Text("\(viewModel.state.fanRPM) RPM")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.callout)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.1), in: Capsule())
                }

                if viewModel.bluetooth.isConnected {
                    Button {
                        viewModel.bluetooth.disconnect()
                    } label: {
                        Label("断开连接", systemImage: "eject.fill")
                    }
                } else {
                    Button {
                        viewModel.isScannerPresented = true
                        viewModel.bluetooth.startScan()
                    } label: {
                        Label("连接散热器", systemImage: "dot.radiowaves.left.and.right")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                }
            }
        }
        .sheet(isPresented: $viewModel.isScannerPresented) {
            DeviceScannerSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.isFreezeCountdownPresented) {
            FreezeModeSafetySheet {
                viewModel.applyFreezeMode(true)
            }
        }
        .alert("固定功率强度提醒", isPresented: $viewModel.isOverclockWarningPresented, presenting: viewModel.pendingManualPreset) { preset in
            Button("取消", role: .cancel) {
                viewModel.pendingManualPreset = nil
            }
            Button("确认切换") {
                viewModel.applyManualPreset(preset)
                viewModel.pendingManualPreset = nil
            }
        } message: { preset in
            if preset.requiredPowerTier == .pd30WOrAbove {
                Text("「\(preset.title)」模式将进一步提高功耗与风扇噪音（需 ≥30W PD 供电），请按需开启。")
            } else {
                Text("选择「\(preset.title)」模式时，请确认充电设备支持 PD 快充协议且功率充足。")
            }
        }
    }

    private var sidebarFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            HStack(spacing: 8) {
                Circle()
                    .fill(viewModel.bluetooth.isConnected ? Color.green : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 1) {
                    Text(viewModel.activeSkin.displayName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Text(viewModel.bluetooth.isConnected ? "BLE 已连接" : "等待设备连接")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }
}
