<div align="center">

# Hostbox App

**Hostbox 面板的移动端客户端 —— 在手机上管理服务器上的项目、容器、镜像、域名与监控，内置 AI 运维助手。**

[![CI](https://github.com/virtheart/HostBox/actions/workflows/ci.yml/badge.svg)](https://github.com/virtheart/HostBox/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.50.2-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84?logo=android&logoColor=white&labelColor=555555)

</div>

---

## 应用截图

> 以下截图均为真机实拍（1440 × 3200）。

<table>
  <tr>
    <td align="center"><img src="preview/home.png" width="230" alt="首页" /><br /><sub><b>首页 · 概览</b></sub></td>
    <td align="center"><img src="preview/projects.png" width="230" alt="项目" /><br /><sub><b>项目列表</b></sub></td>
    <td align="center"><img src="preview/project_canvas.png" width="230" alt="项目画布" /><br /><sub><b>项目画布</b></sub></td>
    <td align="center"><img src="preview/containers.png" width="230" alt="容器" /><br /><sub><b>容器</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="preview/monitor.png" width="230" alt="监控" /><br /><sub><b>监控</b></sub></td>
    <td align="center"><img src="preview/assistant.png" width="230" alt="AI 助手" /><br /><sub><b>AI 助手</b></sub></td>
    <td align="center"><img src="preview/app_store.png" width="230" alt="应用商店" /><br /><sub><b>应用商店</b></sub></td>
    <td align="center"><img src="preview/images.png" width="230" alt="镜像" /><br /><sub><b>镜像管理</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="preview/settings.png" width="230" alt="设置" /><br /><sub><b>设置</b></sub></td>
    <td align="center"><img src="preview/servers.png" width="230" alt="服务器" /><br /><sub><b>多服务器</b></sub></td>
    <td align="center"><img src="preview/notifications.png" width="230" alt="通知中心" /><br /><sub><b>通知中心</b></sub></td>
    <td align="center"><img src="preview/home_scrolled.png" width="230" alt="首页第二屏" /><br /><sub><b>我的应用与最近动态</b></sub></td>
  </tr>
</table>

---

## 功能特性

- **首页概览**：服务器健康状态一目了然，汇总项目 / 运行中容器 / 已绑定域名数量，负载、CPU、内存、存储环图与实时网络速率；聚合「我的应用」与「最近动态」。
- **项目与编排画布**：项目列表按环境（生产 / 测试 / 开发）筛选；自绘项目画布支持拖动节点、拖拽连线、双击添加、缩放平移、自动排版与撤销重做，可在画布和列表视图间切换。
- **容器管理**：查看容器状态、CPU / 内存 / 网络占用、IP 与端口映射，支持启动、停止、重启、暂停、删除，查看日志、在容器内执行命令、修改配置。
- **监控**：1 小时 / 3 小时 / 24 小时 / 7 天 / 30 天趋势曲线，覆盖 CPU、内存、磁盘、网络流量、磁盘 IO、系统负载与容器占用，支持数据导出与告警阈值查看。
- **应用商店**：内置 8 款模板（Redis、MySQL、PostgreSQL、Uptime Kuma、WordPress 等），按「建站与博客 / 数据库与缓存 / 开发与运维」分类，填好端口和参数即可一键部署到现有或新项目。
- **AI 助手**：用一句话巡检服务器、查看容器状态、排查日志报错；工具调用与思考过程透明可见，涉及变更的操作先确认再执行，回复以 SSE 流式返回。
- **域名与镜像**：绑定域名后由面板内置 Caddy 自动申请 HTTPS 证书，可查看到期天数、访问日志与流量；管理本机 Docker 镜像，支持拉取、清理悬空镜像与删除。
- **多服务器**：添加、编辑、切换多台面板服务器；还可以通过已连接的面板经 SSH 向新机器远程安装 Hostbox。
- **通知中心**：告警、部署任务、系统事件统一收口，支持按类型筛选与只看未读。
- **设置与账号**：监控告警、邮件通知、Docker 守护进程配置（镜像加速、日志、数据目录）、AI 模型与 Key、版本与更新、操作审计、账号与成员、登录设备管理、整站备份与恢复。
- **实时与安全**：账号密码登录换取会话令牌，令牌存入系统安全存储（Keychain / Keystore）并在到期前自动续期；WebSocket 实时通道推送概览、项目与通知变化，断线自动退避重连。

---

## 技术栈

| 类别 | 选型 |
| --- | --- |
| 框架 | Flutter 3.50（stable）· Dart 3.14 |
| 状态管理 | Riverpod 2（`flutter_riverpod`） |
| 网络 | Dio 5（REST）· `web_socket_channel`（实时通道）· SSE（AI 流式回复） |
| 本地存储 | `flutter_secure_storage`（Keychain / Keystore） |
| UI 与字体 | `material_ui` · `hugeicons`（SVG 图标）· `gpt_markdown` · 全局 MiSans 字体 |
| 系统能力 | `connectivity_plus` · `share_plus` · `file_picker` · `path_provider` · `url_launcher` |
| 远程装机 | `dartssh2`（SSH） |
| 质量保障 | `flutter_lints` · `flutter_test` · GitHub Actions CI |

---

## 架构概览

```mermaid
flowchart LR
  subgraph App["Hostbox App（Flutter）"]
    UI["UI 层<br/>页面 · 组件 · 主题"] --> State["状态层（Riverpod）<br/>providers · notifiers"]
    State --> Core["核心层<br/>HostboxApi（Dio）· Models · RealtimeClient · ServerStore"]
  end

  Core -->|"REST /api/v1/*"| Panel["Hostbox 面板服务"]
  Core -->|"WebSocket /api/v1/ws"| Panel
  Core -->|"SSE 流式响应"| Panel
  Core <-->|"令牌读写"| Secure["系统安全存储<br/>Keychain / Keystore"]
```

- **UI 层**（`lib/ui/`）：页面（`pages/`）、通用组件（`widgets/`）、主题与图标（`theme/`）、导航（`navigation/`）以及应用外壳 `AppShell`。四个主 Tab 使用针孔幕布转场切换，切走时只隐藏不销毁，页面状态得以保留。
- **状态层**（`lib/core/providers.dart`）：`serversProvider` 管理多服务器列表，`apiProvider` 随当前服务器切换提供 `HostboxApi` 实例，`overviewProvider` / `projectsProvider` / `notificationsProvider` 由实时事件驱动刷新，`aiChatProvider` 承载 AI 对话状态机。
- **核心层**（`lib/core/`）：`HostboxApi` 封装面板 REST 接口，`RealtimeClient` 维护 WebSocket 连接，`ServerStore` 负责令牌的安全存储，`project_graph_ops.dart` 实现画布节点的连接规则与图操作，`ssh_provisioner.dart` 实现远程装机。

```
lib/
├── app.dart                    # 应用根：主题与首页
├── main.dart                   # 入口
├── core/                       # 核心层：API、模型、状态、实时通道、存储
│   ├── api.dart                #   HostboxApi：面板 REST 客户端
│   ├── models.dart             #   数据模型（项目、容器、监控、域名、AI…）
│   ├── providers.dart          #   Riverpod providers 与 notifiers
│   ├── realtime.dart           #   WebSocket 实时事件客户端
│   ├── server_store.dart       #   服务器配置与令牌安全存储
│   ├── assistant.dart          #   AI 助手对话状态机
│   ├── project_graph_ops.dart  #   画布图操作与连接规则
│   └── ssh_provisioner.dart    #   SSH 远程装机
└── ui/
    ├── shell/                  # 应用外壳：底栏、页面栈、针孔转场
    ├── navigation/             # Tab 定义与作用域
    ├── pages/                  # 20+ 页面（首页、项目、容器、监控、域名…）
    ├── widgets/                # 对话框、刷新、骨架屏、容器/画布抽屉
    └── theme/                  # 色彩、图标、图片资源
```

更详细的设计说明见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

---

## 快速开始

### 环境要求

- Flutter 3.50.2（stable 通道），Dart ≥ 3.14.2
- Android：Android SDK（`minSdk 24`，`targetSdk` 跟随 Flutter 默认值）
- iOS：Xcode 与 CocoaPods
- 一台已安装 Hostbox 面板的服务器（一键安装）：

```bash
curl -fsSL https://hostbox.virtheart.com/install.sh | bash
```

### 本地运行

```bash
git clone https://github.com/virtheart/HostBox.git
cd HostBox
flutter pub get
flutter run
```

首次打开 App 时，在服务器页输入**面板地址**、**管理员账号**和**密码**登录。登录后只保存会话令牌与账号名，密码不会落盘。

### 构建发行包

```bash
flutter build apk --release          # Android APK
flutter build appbundle --release    # Android AAB
flutter build ipa --release          # iOS（需先在 Xcode 配置签名）
```

### 调试参数（仅 Debug 构建）

| Dart Define | 说明 |
| --- | --- |
| `HB_SEED_ADDRESS` / `HB_SEED_USER` / `HB_SEED_PASS` | 启动时自动登录并预置一台服务器，省去每次重装后手填地址和账号 |
| `HB_START_PAGE` | 启动后直达指定页面，取值如 `settings`、`system`、`audit`、`domains`、`monitor`、`containers`、`assistant`、`notifications`、`backup`、`account`、`provision`、`ai`、`project`、`files`、`exec` |

```bash
flutter run \
  --dart-define=HB_SEED_ADDRESS=http://192.168.1.10:7170 \
  --dart-define=HB_SEED_USER=admin \
  --dart-define=HB_SEED_PASS=your-password
```

> `HB_SEED_*` 与 `HB_START_PAGE` 只在调试时生效，Release 构建不会携带这些行为。

---

## 测试与 CI

```bash
flutter analyze   # 静态分析
flutter test      # 全部单元测试与 Widget 测试
```

当前包含 11 个测试文件、38 条用例，覆盖：

- 项目画布的连接规则、节点 / 连线命中检测、撤销重做快照与域名校验
- 项目生命周期状态的映射（部署中、异常、降级、已停止）
- SSH 远程装机的命令转义、输出清理、镜像源选择与错误提取
- 版本号比较与更新信息解析、应用商店模板 / 版本锁定模型
- 窄屏（320 / 360 px）响应式布局、AI 未配置引导、骨架屏、弹窗与 Toast
- 首页概览 / 应用 / 动态渲染、四个 Tab 与 AI 入口、MiSans 字体与图片资源打包

CI（[`.github/workflows/ci.yml`](.github/workflows/ci.yml)）在每次 push 到 `main` 和 Pull Request 时自动执行 `flutter analyze` 与 `flutter build apk --debug`。

---

## 相关仓库

| 仓库 | 技术栈 | 说明 |
| --- | --- | --- |
| [hostbox-service](https://github.com/virtheart/hostbox-service) | Go · SQLite · Caddy | 面板服务端主程序：REST API、WebSocket、Docker / Compose 管理、域名与 HTTPS 网关 |
| [hostbox-web](https://github.com/virtheart/hostbox-web) | React · TypeScript · Ant Design | Web 管理控制台，构建产物内嵌进服务端二进制 |
| [hostbox-platform](https://github.com/virtheart/hostbox-platform) | Next.js · Tailwind CSS | 官网与分发后端：`install.sh`、版本查询与二进制下载 |

---

## 开发文档

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — 整体架构、分层设计、状态管理、实时通道、AI 助手与界面体系
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) — 环境搭建、日常调试、新增页面 / 接口的约定、测试与提交规范

---

## 版权声明

Copyright © virtheart. All rights reserved.