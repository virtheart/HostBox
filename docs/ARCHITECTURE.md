# Hostbox App · 架构设计

本文说明 Hostbox 移动端（`virtheart/HostBox`）的整体结构、分层职责与关键交互流程。服务端接口的完整定义以 [hostbox-service](https://github.com/virtheart/hostbox-service) 为准，这里只描述 App 如何消费它们。

## 1. 定位与边界

Hostbox App 是 Hostbox 面板的移动端客户端。它不直接操作 Docker，也不保存任何业务数据，所有操作都通过面板服务提供的 REST API 完成，实时变化由 WebSocket 推送：

```
App（Flutter）  ⇄  Hostbox 面板服务（hostbox-service，Go）  ⇄  Docker / Caddy / 主机
       │
       └─ 令牌存入 Keychain（iOS）/ Keystore（Android）
```

- 连接对象是一台或多台面板服务器，每台由「地址 + 账号 + 会话令牌」描述。
- 面板地址统一归一化后作为 API 根路径：`{base}/api/v1`；WebSocket 为 `{ws|wss}://{base}/api/v1/ws?token=...`。
- 登录采用账号密码换取会话令牌（默认 7 天有效），App 只持久化令牌与账号名，**不保存密码**。令牌失效时页面给出「重新登录」引导，而不是误报网络错误。
- AI 助手是服务端能力的转发：模型配置、对话记录、工具执行都在服务端，App 负责 SSE 流式渲染与「确认再执行」的交互。

## 2. 分层结构

```
┌──────────────────────────────────────────────────────────────┐
│  UI 层  lib/ui/                                              │
│   pages/      业务页面（首页、项目、容器、监控、AI 助手…）      │
│   widgets/    通用组件（底栏、对话框、骨架屏、抽屉、对话框）     │
│   shell/      应用外壳：Tab 栈、针孔转场、心跳、AI 入口         │
│   theme/      AppColors / AppIcons / AppAssets               │
└──────────────────────────▲───────────────────────────────────┘
                           │ ref.watch / ref.read
┌──────────────────────────┴───────────────────────────────────┐
│  状态层  lib/core/providers.dart · assistant.dart            │
│   serversProvider → activeServerProvider → apiProvider       │
│   overviewProvider / projectsProvider / notificationsProvider │
│   aiChatProvider（AiChatController）                          │
└──────────────────────────▲───────────────────────────────────┘
                           │
┌──────────────────────────┴───────────────────────────────────┐
│  核心层  lib/core/                                           │
│   HostboxApi（Dio）  Models  RealtimeClient  ServerStore     │
│   project_graph_ops  ssh_provisioner  format                 │
└──────────────────────────────────────────────────────────────┘
```

```
lib/
├── main.dart                 # runApp
├── app.dart                  # MaterialApp：主题、字体、首页
├── core/
│   ├── api.dart              # HostboxApi：/api/v1 全部接口 + SSE
│   ├── models.dart           # 数据模型（约 60 个类）
│   ├── providers.dart        # 服务器、活动服务器、API、概览/项目/通知/更新等 provider
│   ├── realtime.dart         # RealtimeClient：每台服务器一条 WebSocket
│   ├── server_store.dart     # 服务器配置与令牌的安全存储
│   ├── assistant.dart        # AiChatController：对话列表、流式块、待确认操作
│   ├── project_graph_ops.dart# 画布节点/连线的纯函数操作与命中检测
│   ├── ssh_provisioner.dart  # 远程装机脚本生成、执行与输出解析
│   └── format.dart           # 字节、速率、时间等格式化工具
└── ui/
    ├── shell/
    │   ├── app_shell.dart    # 应用外壳（四 Tab、心跳、续期、AI 入口、调试直达）
    │   └── pinhole_switcher.dart  # Offstage 保活 + 针孔幕布切换动画
    ├── navigation/
    │   ├── app_tab.dart      # AppTab 枚举（首页/项目/容器/监控）及图标、页面映射
    │   └── tab_scope.dart    # 向子树暴露当前 Tab
    ├── pages/                # 20 个页面文件（部分含子页面类）
    ├── widgets/              # 17 个通用组件
    └── theme/
        ├── app_colors.dart   # 色彩 tokens
        ├── app_icons.dart    # hugeicons 封装与自定义图标
        └── app_assets.dart   # 图片与字体资源
```

## 3. 核心层

### 3.1 HostboxApi（`api.dart`）

对 Dio 的薄封装，只描述「有哪些接口」：

- `BaseOptions`：`baseUrl = '$base/api/v1'`，连接/发送/接收超时均为 20s；`followRedirects = false`（避免把 `Authorization` 带到其他域名）；4xx 以下视为成功。
- 请求拦截器：令牌非空时附加 `Authorization: Bearer <token>`，统一 `Accept: application/json`，并设置 `User-Agent: HostBox/0.1.0 (iOS|Android|macOS)`，服务端据此在「登录设备」里区分手机 App 与浏览器。
- 错误统一为 `ApiException(message, status)`，`isAuth` 在 401/403 时为真，调用方据此区分「需要重新登录」与「网络异常」。
- 静态方法 `HostboxApi.login(address, username, password)` 走 `POST /auth/login`，返回 `LoginSession(token, expiresAt, ...)`；`refresh()` 走 `POST /auth/refresh` 换新令牌。

接口按资源分组（均相对 `/api/v1`）：

| 分组 | 代表接口 |
| --- | --- |
| 认证 | `POST /auth/login` · `POST /auth/refresh` |
| 系统 | `GET /system/info` · `GET /system/update` · `POST /system/upgrade` · `PUT /system/update` · `POST /system/restart` · `GET /audit` |
| 概览 | `GET /overview` |
| 项目 | `GET /projects` · `GET /projects/{id}` · `POST/PATCH/DELETE /projects` · `PUT /projects/{id}/graph` · `PUT /projects/{id}/compose` · `POST /projects/{id}/{deploy\|stop\|restart\|upgrade\|rollback}` · `POST /projects/stop-all` · `POST /projects/delete-all` · `GET /projects/{id}/deploys` · `GET /jobs/{id}` · 项目日志 / exec / 密码 |
| 项目文件 | `GET /projects/{id}/files` · `GET /projects/{id}/files/read` · `POST /projects/{id}/files/write` |
| 容器 | `GET /containers` · `GET /containers/stats` · `GET /containers/{id}` · `POST /containers/{id}/{action}` · `POST /containers/{id}/recreate` · `PUT /containers/{id}/config` · `DELETE /containers/{id}` · `GET /containers/{id}/logs` · `POST /containers/{id}/exec` · `POST /containers/stop-all` · `POST /containers/remove-all` |
| 镜像 | `GET /images` · `POST /images/pull` · `DELETE /images/{id}` · `POST /images/prune` |
| 监控 | `GET /monitor/series` · 指标导出 |
| 域名 | `GET /domains` · `POST /domains` · `DELETE /domains/{id}` · `GET /domains/traffic` |
| 应用商店 | `GET /store/apps` · `POST /store/install` · `GET /projects/{id}/store-update` · `POST /projects/{id}/store-pin` · `POST /projects/{id}/store-upgrade` |
| 通知 | `GET /notifications` · `POST /notifications/{id}/{read\|unread}` · `POST /notifications/read-all` |
| 设置 | `GET/PUT /docker/config` · `GET/PUT /settings/email` + `/test` · `GET/PUT /settings/alerts` + `/history` + `/test` · `GET/PUT /settings/assistant` + `/test` · `PUT /settings/password` · `GET /settings/sessions` + `DELETE` + `/revoke` · `GET/POST/DELETE /settings/members` |
| 备份 | `GET /backup`（下载整站备份）· `POST /backup/restore` |
| AI 助手 | `GET /assistant/chats` · `GET/DELETE /assistant/chats/{id}` · 发消息（SSE 流式）· `POST /assistant/confirm` |
| 远程装机 | `POST /servers/provision` · `GET /servers/provision/{id}` |

### 3.2 数据模型（`models.dart`）

全部为不可变模型 + `fromJson` 工厂，按用途大致分为：

- 服务器与概览：`ServerInfo`、`Usage`、`OverviewCounts`、`Overview`、`ServiceState`
- 项目与画布：`ProjectSummary`、`ProjectDetail`、`GraphNode` / `GraphNodeData` / `GraphPort`、`GraphEdge`、`DeployRecord`、`Job`、`ProjectFile`
- 容器与镜像：`ContainerInfo`、`PortInfo`、`ContainerStat`、`DockerImage`
- 监控与域名：`SeriesPoint`、`MonitorSeries`、`HostTraffic`、`AccessLine`、`DomainInfo`
- AI：`AiConfig`、`AiChat`、`AiChatDetail`、`AiPending`、`AiUsage`，以及 sealed 的 `AiBlock`（`AiUserBlock` / `AiBotBlock` / `AiThinkBlock` / `AiCallBlock`）
- 设置：`DockerConf`、`EmailConf`、`AlertConf`、`AlertWindow`、`AlertLive`、`MemberInfo`、`DeviceSession`、`AuditEntry`、`UpdateInfo`
- 应用商店：`StoreMeta`、`StoreAppTemplate`、`StoreAppVersion`、`StoreAppComponent`、`StoreAppParam`、`StoreUpdateInfo`
- 远程装机与通知：`ProvisionStep`、`ProvisionJob`、`NotificationInfo`、`NotificationCount(s)`

### 3.3 ServerStore（`server_store.dart`）

- 使用 `flutter_secure_storage` 持久化两个键：`hostbox.servers.v1`（服务器列表 JSON）与 `hostbox.active.v1`（当前选中的服务器 id）。
- `ServerConfig` 字段：`id`、`name`、`address`、`token`、`username`、`tokenExpiresAt`。**不包含密码字段**——密码只在添加/重新登录时使用一次。
- 令牌过期后（`token` 被清空但记录仍在），编辑该服务器重新输入密码即可，服务器上的其他配置不受影响。

### 3.4 RealtimeClient（`realtime.dart`）

- 每台服务器一条连接：`ws(s)://{base}/api/v1/ws?token=...`，地址由 `ServerConfig.address` 推导（`http → ws`，`https → wss`）。
- 收到消息反序列化为 `RealtimeEvent` 的三种子类：`OverviewEvent`（整体概览快照）、`ProjectsEvent`（项目摘要列表）、`NotificationEvent`（单条通知）。
- 断线后按 1s、2s、4s… 指数退避重连，单次间隔封顶 30s；连接成功收到任意消息即重置退避计数。
- 事件流为 broadcast Stream，由 Provider 监听并写入对应 notifier。

### 3.5 AI 助手状态机（`assistant.dart`）

- `AiChatState` 持有：最近的对话列表 `chats`、当前 `chatId`、已落库内容 `blocks`、正在流式输出的 `live`、`busy`、等待确认的 `pending`（`AiPending`）与用量 `usage`。
- `AiChatController` 负责 `loadChats()`、打开/删除对话、发送消息并消费 SSE：按事件类型（文本、思考、工具调用、确认请求等）增量更新 `live`，流结束后以服务端落库内容为准（`blocks` 替换 `live`）。
- 遇到需要变更服务器的工具调用，服务端返回 `confirm` 事件，状态机挂起为 `pending`；用户点确认或拒绝后调用 `POST /assistant/confirm` 继续。
- 切换服务器时整个 `aiChatProvider` 重建，对话互不串台。

### 3.6 画布图操作（`project_graph_ops.dart`）

与 Flutter 无关的纯函数，方便单测：节点 / 边的命中检测、合法连接规则（端口方向、类型与重复校验）、拖拽连线目标判定、节点复制与删除、域名格式校验、快照捕获与恢复等。页面层只负责手势、绘制与撤销/重做栈（最多保留 50 步）。

### 3.7 SSH 远程装机（`ssh_provisioner.dart`）

面向「从一台已连接的面板，把 Hostbox 装到另一台新机器」的场景：生成远程安装命令（对参数做 shell 转义）、通过 `dartssh2` 执行或配合服务端 `/servers/provision` 任务，解析安装输出为 `ProvisionStep` 进度；输出清理、镜像源选择与错误提取都在此文件内，并有对应单测。

## 4. 状态管理（Riverpod）

| Provider | 类型 | 职责 |
| --- | --- | --- |
| `serverStoreProvider` | `Provider<ServerStore>` | 安全存储读写 |
| `serversProvider` | `AsyncNotifierProvider<Servers, List<ServerConfig>>` | 服务器列表增删改、登录、切换、令牌续期（`renewExpiring`） |
| `activeIdProvider` | `AsyncNotifierProvider<ActiveId, String?>` | 当前活动服务器 id |
| `activeServerProvider` | `Provider<ServerConfig?>` | 由 `serversProvider` + `activeIdProvider` 派生 |
| `apiProvider` | `Provider<HostboxApi?>` | 随活动服务器重建；无服务器时为 `null` |
| `overviewProvider` | `AsyncNotifierProvider<OverviewNotifier, Overview>` | 概览数据 + `silentRefresh()` |
| `projectsProvider` | `AsyncNotifierProvider<ProjectsNotifier, List<ProjectSummary>>` | 项目列表 + `silentRefresh()` |
| `notificationsProvider` | `AsyncNotifierProvider<NotificationsNotifier, List<NotificationInfo>>` | 通知列表与未读计数 + `silentRefresh()` |
| `heartbeatProvider` | `StateProvider<int>` | 30s 心跳计数器，供页面按需监听 |
| `connectivityProvider` | `StreamProvider<bool>` | `connectivity_plus` 网络状态 |
| `updateInfoProvider` / `dismissedUpdateVersionProvider` | `FutureProvider` / `StateProvider` | 版本更新检查与忽略版本 |
| `aiConfiguredProvider` | `FutureProvider<bool>` | 是否已配置 AI，用于 AI 入口的引导 |
| `aiChatProvider` | 状态机 notifier | 见 3.5 |

数据流要点：

1. **登录**：`Servers.add()` 调用 `HostboxApi.login`，成功后写入 `ServerConfig` 并设为活动服务器。
2. **令牌续期**：`renewExpiring()` 在 App 启动、每 6 小时、以及从后台恢复时检查；到期时间未知或距到期不足 2 天时调用 `refresh()` 换新；1 分钟内重复调用会被节流。遇到 401 则清空令牌让页面显示「重新登录」，断网等临时失败保持原样。
3. **实时刷新**：`RealtimeClient` 事件推入各 notifier；`silentRefresh()` 与心跳兜底（每 30s 触发一次静默刷新，不显示加载态）。
4. **切换服务器**：`activeIdProvider` 变化 → `apiProvider` 重建 → 概览 / 项目 / 通知 / AI 等 provider 随之重新拉取。

## 5. 应用外壳与导航

- `AppShell` 是 `MaterialApp.home`。它读取 `serversProvider`：
  - 列表为空 → 直接渲染 `ServersPage`（空态只有一个「添加服务器」入口）；
  - 否则渲染 `PopScope` + 主体页面栈 + `AppBottomBar`。Android 上连续两次返回才退出（`PopScope` 拦截并 Toast 提示）。
- 四个主 Tab 定义在 `AppTab` 枚举（`home / projects / containers / monitor`，中文标签「首页 / 项目 / 容器 / 监控」）。**满屏 AI 按钮不是 Tab**，它是随时可唤起的动作：点击时先检查 `aiConfiguredProvider`，未配置则跳转 AI 设置，已配置则打开 `AssistantPage`。
- 页面栈由 `PinholeSwitcher` 承载：每个 Tab 的页面只 `build` 一次，切走后用 `Offstage` 保活（滚动位置、表单状态、画布视口不丢）；切换时播放「针孔幕布」转场（`lib/ui/shell/pinhole_switcher.dart`）——点阵幕布从四角向中心合拢、中间圆形针孔缩到 0 后换页，再从中心张开露出新页，页面本身不做位移动画。
- 添加/删改 Tab 只需改 `AppTab` 枚举的标签、图标与页面映射，底栏、页面栈、顺序会一起联动。
- `AppShell` 还负责：
  - 30s 心跳 `Timer.periodic` → 触发各 provider 的 `silentRefresh()`；
  - 6h 续期定时器 + `didChangeAppLifecycleState(resumed)` 时立即续期与心跳；
  - 调试构建下的 `HB_START_PAGE` 直达（见开发文档）。

## 6. 界面体系（`lib/ui/theme`、`lib/ui/widgets`）

**色彩**（`AppColors`，暖白底 + 橙色主色）：

| Token | 值 | 用途 |
| --- | --- | --- |
| `canvas` | `#FCF7EF` | 页面底色 |
| `surface` | `#FFFFFF` | 卡片表面 |
| `ink` / `inkMuted` / `inkFaint` | `#2B241B` / `#7A7062` / `#9C9183` | 主 / 次 / 弱文字 |
| `accent` / `accentLight` / `accentSoft` | `#F4550F` / `#FFB36B` / 33% 透明度 | 主色、渐变、浅底 |
| `curtain` | `#EFEDE7` | 针孔幕布 |
| `glass` / `glassSoft` | 约 78% / 62% 白 | 玻璃质感卡片与输入框 |
| `ok*` / `warn*` / `danger*` / `info*` | 淡底 + 深字 | 状态标签 |
| `skeleton` / `skeletonHighlight`（暗色版） | — | 骨架屏 |

- **字体**：全局 `fontFamily: 'MiSans'`，随包携带 400 / 500 / 600 / 700 四个字重（`assets/fonts/`）。
- **图标**：统一封装为 `AppIconData`（`hugeicons` 的 SVG 图标 + 自定义填充），`AppIcons` 提供导航、功能与语义图标；底栏、页面、空态共用同一套图标语义。
- **背景**：`AppBackground` 绘制渐变与柔光斑块；卡片普遍使用 `AppColors.glass` + 细描边。
- **通用组件**：
  - `PageScaffold` / `TabPage`：统一标题区、返回按钮、下拉刷新（`AppRefresh`）与内容区；
  - `AppBottomBar`：四个 Tab 图标 + 选中胶囊 + 右侧 AI 按钮；
  - `SegmentedPills` / `UnderlineTabs`：分段筛选与标签页；
  - `Skeletons`：首页、列表、详情等骨架屏；
  - `AppDialogs` / `AppToast`：统一样式的确认弹窗与轻提示；
  - 抽屉类：`ContainerSheet`、`ContainerLogsSheet`、`ContainerExecSheet`、`ContainerConfigSheet`、`CreateProjectSheet`、`ProjectCanvasSheets`；每个页面文件夹内另有子组件（如 `home/home_data.dart`、`home/home_widgets.dart`）。

## 7. 页面与接口对应

| 页面 | 文件 | 主要接口 | 说明 |
| --- | --- | --- | --- |
| 首页 | `home_page.dart` + `home/` | `GET /overview`、`GET /projects`、`GET /system/info` | 状态卡、资源环、快捷入口（应用商店 / 新建项目 / 域名管理 / 镜像管理）、我的应用、最近动态 |
| 项目列表 | `projects_page.dart` | `GET /projects` | 按环境筛选、新建项目抽屉 |
| 项目画布 / 列表 | `project_page.dart` | `GET /projects/{id}`、`PUT .../graph`、`PUT .../compose`、部署/停止/重启/回滚、`/deploys` | 画布视图与列表视图切换；拖动、连线、缩放、自动排版、撤销重做；部署记录、环境变量、节点详情 |
| 项目文件 | `project_files_page.dart` | `/projects/{id}/files*` | 文件浏览与编辑（`ProjectFileEditPage`） |
| 容器 | `containers_page.dart` | `/containers`、`/containers/stats`、`/{id}/action`、日志、exec、配置、重建、删除 | 列表筛选、指标、详情抽屉 |
| 监控 | `monitor_page.dart` | `GET /monitor/series`、指标导出 | 1h / 3h / 24h / 7d / 30d 五档；7d、30d 仅主机指标 |
| 域名 | `domains_page.dart`、`domain_log_page.dart` | `/domains`、`/domains/traffic` | 绑定、证书到期天数、流量与访问日志 |
| 镜像 | `images_page.dart` | `/images*` | 拉取、清理悬空镜像、删除 |
| 应用商店 | `app_store_page.dart` | `/store/apps`、`/store/install`、项目商店更新/锁定/升级 | 搜索、分类筛选、参数表单、部署进度 |
| AI 助手 | `assistant_page.dart` | `/assistant/chats*`、`/assistant/confirm` | SSE 流式、思考/工具调用块、待确认操作、对话历史抽屉 |
| 通知中心 | `notifications_page.dart` | `/notifications*` | 类型筛选（全部 / 告警 / 任务 / 系统）、未读标记与全部已读 |
| 服务器 | `servers_page.dart` | `GET /system/info`、`/servers/provision*` | 服务器列表、添加/编辑/重新登录、切换、多服务器卡片 |
| 远程装机 | `provision_page.dart` | `/servers/provision` + SSH | 目标主机、SSH 密码、面板端口、管理员密码、服务选择、实时步骤进度 |
| 设置 | `settings_page.dart` 及子页 | `/settings/*`、`/docker/config`、`/system/update` | 入口聚合：告警/邮件/Docker/AI/密码/会话/成员/更新/审计/备份/账号 |
| 系统与更新 | `system_page.dart` | `/system/update`、`/system/upgrade`、`/system/restart`、`/audit` | 版本检查、升级任务、重启；`AuditPage` 操作审计 |
| 告警历史 | `alert_history_page.dart` | `/settings/alerts/history` | 按时间范围查看告警触发记录 |
| 备份恢复 | `backup_page.dart` | `GET /backup`、`POST /backup/restore` | 整站备份下载并调用系统分享；选择备份包恢复 |
| 账号 | `account_page.dart` | `/settings/password`、`/settings/sessions*` | 修改密码、登录设备管理 |
| AI 设置 | `ai_settings_page.dart` | `GET/PUT /settings/assistant`、`/settings/assistant/test` | 模型、地址、Key 与连通性测试 |
| 服务器离线 | `widgets/server_offline.dart` | — | 离线 / 鉴权失败时的统一占位与重试 |

## 8. 关键交互流程

### 8.1 首次连接

1. 启动 → `serversProvider` 从安全存储读取列表；为空则 `AppShell` 渲染 `ServersPage`。
2. 填写地址（如 `https://panel.hostbox.virtheart.com` 或 `http://IP:端口`）、管理员账号与密码。
3. 调用 `POST /auth/login`，成功后保存 `ServerConfig`（含 `tokenExpiresAt`）并设为活动服务器。
4. 后续请求由 `apiProvider` 提供的 `HostboxApi` 携带 Bearer 令牌；WebSocket 使用同一令牌连接。

### 8.2 令牌续期与失效

- 触发时机：启动、每 6 小时、后台恢复。
- 规则：到期时间未知或不足 2 天 → `POST /auth/refresh`；同一分钟最多检查一次。
- 失败处理：401/403 清空令牌，页面展示「重新登录」入口（通过编辑服务器重新输入密码）；网络类错误保留现有令牌，下次再试。

### 8.3 实时数据与兜底刷新

- WebSocket 事件推送概览、项目、通知的最新状态；
- 无论 WebSocket 是否正常，30s 心跳都会静默刷新这三类数据，页面不闪加载态；
- 手动下拉刷新（`AppRefresh`）走同一套 `refresh` 路径。

### 8.4 项目画布编辑

- 画布读取 `GET /projects/{id}` 返回的 `nodes` / `edges` 与 `compose`；
- 本地手势操作命中节点/端口后调用 `project_graph_ops.dart` 判定合法性并写入内存图；
- 每次变更前压入撤销栈；保存时根据当前视图 `PUT .../graph` 或 `PUT .../compose`，服务端持久化后 Web 与 App 共享同一布局；
- 切换服务器或项目时清空撤销/重做栈。

### 8.5 AI 助手对话

1. 进入页面加载 `/assistant/chats`；新建或打开对话加载 `GET /assistant/chats/{id}`。
2. 发送消息：`POST` 发起并读取 SSE 流，依次渲染 `think`、文本、`tool`（工具调用及结果）块。
3. 服务端返回 `confirm` 时挂起为「待确认操作」卡片，用户确认/拒绝后调用 `/assistant/confirm` 继续生成。
4. 流结束以落库内容为准；用量（`AiUsage`）在对话头部展示。

### 8.6 应用商店部署

- `GET /store/apps` 返回模板、分类、版本与已安装次数；
- 选择模板 → 填端口等参数 → `POST /store/install`（安装到现有项目 `projectId` 或新建项目）；
- 已安装应用可检查 `/store-update`、锁定版本 `store-pin` 或升级 `store-upgrade`。

## 9. 测试策略

测试位于 `test/`，共 11 个文件、38 条用例：

| 文件 | 覆盖点 |
| --- | --- |
| `widget_test.dart` | 首页概览 / 应用 / 动态渲染，四 Tab 与 AI 入口，离线占位，字体与图片资源打包 |
| `project_graph_ops_test.dart` | 画布连接规则、命中检测、撤销重做快照、域名校验 |
| `lifecycle_status_test.dart` | 项目生命周期状态映射与文案 |
| `responsive_and_ai_ui_test.dart` | 320 / 360 px 窄屏不溢出，AI 未配置引导 |
| `ssh_provisioner_test.dart` | SSH 命令转义、输出清理、镜像源选择、错误提取 |
| `store_pin_and_models_test.dart` | 商店版本锁定与模板/版本模型解析 |
| `update_semver_test.dart` | 版本号比较与更新信息解析 |
| `app_dialogs_test.dart` | 通用确认弹窗 |
| `app_icon_padding_test.dart` | 图标视觉尺寸一致性 |
| `app_toast_test.dart` | 轻提示组件 |
| `skeletons_test.dart` | 骨架屏组件 |

测试用 `ProviderScope.overrides` 注入假 `apiProvider` 等依赖，不依赖真实服务器；画布与装机逻辑保持纯函数以便直接单测。

## 10. 约定

- 网络层不吞错误：所有失败以 `ApiException` 上抛，页面按 `isAuth` 与 `status == null` 分别给出「重新登录」与「检查网络」引导。
- 模型不持有 `BuildContext` 或 `Widget`；与 UI 相关的格式化放在 `format.dart` 或主题层。
- 页面状态用 `StatefulWidget`，跨页共享状态一律走 Riverpod；不在页面间传 `HostboxApi` 实例。
- 所有新增接口先加到 `HostboxApi`，再在 provider / `AiChatController` 中消费。
- 颜色、字体、圆角、间距一律引用 `AppColors` / `AppIcons` / `AppAssets`，不写裸色值。