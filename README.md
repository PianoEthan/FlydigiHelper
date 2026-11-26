# FlydigiHelper

<p align="left">
  <img src="https://img.shields.io/badge/Platform-macOS%2015%2B-000000?style=flat-square&logo=apple" alt="macOS 15+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0">
  <img src="https://img.shields.io/badge/Protocol-Bluetooth%20LE-0082FC?style=flat-square&logo=bluetooth&logoColor=white" alt="BLE">
  <img src="https://img.shields.io/badge/License-GPLv3-blue?style=flat-square" alt="License: GPLv3">
</p>

**FlydigiHelper** 是一款原生 **macOS** 桌面端与菜单栏飞智散热器控制工具，基于 SwiftUI、Swift Charts 与 CoreBluetooth 构建，无需手机端「飞智游戏厅」，即可在 Mac 上通过低功耗蓝牙（BLE）实时监控并控制飞智全系列半导体散热背夹。

---

## ✨ 功能特性

- **多机型与联名外观自动识别**
  - 自动识别连接设备的型号与 `ipType` 联名版本（EVA 零号机 / 明日香 / 初号机、昔涟、丹恒·饮月、PANDAER、镜流、甘雨、航海王、崩坏 3 等），支持手动切换外观预览。
- **实时遥测与温度走势图**
  - 实时显示冷面温度（支持零下结冰区间）、风扇转速（RPM）、制冷输出强度与 PD 供电能力（`<20W` / `20W PD` / `≥30W PD`）。
  - 交互式温度走势曲线，鼠标悬停可精确查看任意时间点的温度与转速。
- **多模式散热调节**
  - **智能变频**：静音 / 极寒（强劲）智能控温。
  - **固定功率**：节能 / 标准 / 强劲 / 极强多档位切换；B6/B6X/B7/B7X/B3 支持无级风速滑块。
  - **专家模式**（B8X / B7X / B7）：自定义目标温度上限、风扇转速上限与制冷功率档位。
  - **自由变频 9 段曲线**（B9X）：`-12℃ ~ +12℃` 九点温控功率曲线可视化编辑（自动校验单调递增与供电上限）。
  - **超频结冰体验 & 快捷切换**：支持 B8X / B9X 一键开启结冰体验（含 7 秒安全倒计时）与实体电源键长按快捷切换模式映射。
- **RGB 灯效控制**
  - 实时跟随散热器当前光效（流光、呼吸、渐变、切换、多色旋转、跳动、常亮、律动、赛博朋克、碰撞、主题灯效、变频旋转等）。
  - 支持速度、亮度、多色色板增删与吸管配色。
- **定时、保护与 macOS 集成**
  - 定时关机（支持单次 / 重复，B8X / B9X）、过冷防凝露保护、过热保护告警横幅。
  - **macOS 顶部菜单栏常驻**：实时展示温度与转速，快捷切换散热模式与灯光。
  - **开机自动启动**：基于 `SMAppService` 原生登录项管理，并支持启动自动重连上次设备。
  - **BLE 报文日志**：内建 `0xFFE1` / `0xFFE4` 收发报文监控，方便协议调试。

---

## 📱 已适配设备矩阵

基于 CoreBluetooth 共享 GATT 服务（Service `0000FFE0` / Write `0000FFE1` / Notify `0000FFE4`）实现全系兼容：

| 设备型号 | 蓝牙广播名 | 智能变频 | 固定功率 | 专家模式 | 自由变频曲线 | 超频结冰 | 定时关机 | RGB 编程灯效 | 过冷保护 |
|---|---|---|---|---|---|---|---|---|---|
| **Flydigi B9X** | `Flydigi B9X` | ✅ | ✅ | — | ✅ (9 段) | ✅ | ✅ | ✅ (12 种) | ✅ |
| **Flydigi B8X** | `Flydigi B8X` | ✅ | ✅ | ✅ (1~20℃) | — | ✅ | ✅ | ✅ (8 种) | ✅ |
| **Flydigi B7X** | `Flydigi B7X` | ✅ | ✅ | ✅ (6~16℃) | — | — | — | ✅ (5 种) | ✅ |
| **Flydigi B7** | `Flydigi B7` | ✅ | ✅ | ✅ (6~16℃) | — | — | — | ✅ (4 种) | ✅ |
| **Flydigi B6X** | `Flydigi B6X` | ✅ | ✅ (含无级转速) | — | — | — | — | ✅ (5 种) | ✅ |
| **Flydigi B6** | `Flydigi B6` | ✅ | ✅ (含无级转速) | — | — | — | — | ✅ (4 种) | ✅ |
| **Flydigi B5X / B5Pro** | `Flydigi B5X` / `Flydigi B5Pro` | ✅ | ✅ | — | — | — | — | 基础灯效 | — |
| **Flydigi B5** | `Flydigi B5` | ✅ | ✅ | — | — | — | — | 基础灯效 | — |
| **Wasp Wing 2 Pro (B3)** | `Flydigi Waspwing2 Pro` | — | ✅ (无级风速) | — | — | — | — | 开关控制 | — |

---

## 🛠 环境要求与构建

### 系统要求
- **macOS 15.0 (Sequoia)** 或更高版本
- **Swift 6.0+**（Xcode 16+ 或 Swift Toolchain）
- 支持低功耗蓝牙（BLE）的 Mac 设备

### 目录结构

```text
FlydigiHelper/
├── LICENSE                          # GNU General Public License v3.0
├── README.md                        # 项目说明文档
├── Package.swift                    # Swift Package 配置
├── build_app.sh                     # 快速构建 FlydigiHelper.app
├── build_dmg.sh                     # 快速构建 FlydigiHelper.dmg 安装镜像
├── Packaging/
│   ├── AppIcon1024.png              # 应用图标源图
│   ├── FlydigiHelper.entitlements
│   ├── Info.plist
│   └── build_app.sh                 # Release 编译、打包与签名脚本
├── Sources/
│   ├── FlydigiCoolerProtocol/       # 纯 Swift 协议编解码与机型模型库
│   └── FlydigiHelperApp/            # macOS SwiftUI + CoreBluetooth 主程序
└── Tests/
    └── FlydigiCoolerProtocolTests/
```

### 运行单元测试

```bash
swift test
```

### 快速构建 `.app` / `.dmg`

```bash
# 仅构建签名的 FlydigiHelper.app（输出至 FlydigiHelper/dist/FlydigiHelper.app）
./build_app.sh

# 构建并打包为 DMG 安装镜像（输出至 FlydigiHelper/dist/FlydigiHelper.dmg）
./build_dmg.sh
```

脚本均会将产物输出到当前项目目录内的 `dist/` 下（不会跑到仓库外层目录），并自动生成 `AppIcon.icns` 及完成含蓝牙权限的签名（ad-hoc codesign）。

> **提示**：首次运行请在「系统设置 → 隐私与安全性 → 蓝牙」中允许 **FlydigiHelper** 使用蓝牙，且确保散热器当前未同时连接在手机端「飞智游戏厅」上。

---

## 📄 开源协议

本项目基于 **GNU General Public License v3.0 (GPLv3)** 协议开源，详见 [LICENSE](LICENSE)。

您可以自由使用、研究、修改和分发本软件的源代码或衍生作品，但任何衍生作品同样必须以 GPLv3 协议开源并保留原作者版权声明。

---

## ⚠️ 免责声明

- 本项目为开源社区非官方工具，与飞智科技（Flydigi）无任何官方关联；相关产品名称、设备形象与联名素材版权归飞智科技及对应版权方所有。
- 超频模式与极寒结冰体验可能涉及更高功耗与凝露风险，使用前请务必阅读设备安全说明并确认供电线材符合规格。
