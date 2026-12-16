# Hostbox App · 开发指南

面向参与 `virtheart/HostBox` 开发的协作者：环境搭建、日常运行与调试、代码约定和提交规范。

## 1. 环境要求

| 工具 | 版本 | 说明 |
| --- | --- | --- |
| Flutter | 3.50.2（stable） | 与 CI 保持一致 |
| Dart | ≥ 3.14.2 | 随 Flutter 附带 |
| Android SDK | minSdk 24 | 用于 Android 真机 / 模拟器调试与构建 |
| Xcode + CocoaPods | 最新稳定版 | 仅 iOS / macOS 构建需要 |

检查环境：

```bash
flutter --version
flutter doctor -v
```

常用平台工具（`dart format`、`flutter analyze`、`flutter test`）随 SDK 提供，不引入额外工具链。

## 2. 获取与运行

```bash
git clone https://github.com/virtheart/HostBox.git
cd HostBox
flutter pub get
flutter run
```

- 真机调试建议使用无线 ADB：`adb pair <ip>:<port>` + `adb connect <ip>:<port>`，之后 `flutter devices` 即可看到设备。
- 至少准备一台已运行 Hostbox 面板的服务器用于联调；也可以用 [hostbox-service](https://github.com/virtheart/hostbox-service) 在本机或云主机上按 README 启动。
- 首次启动没有已保存服务器时会进入「服务器」页，填写面板地址、管理员账号与密码即可登录。

### 构建

```bash
flutter build apk --debug            # 与 CI 一致的调试包
flutter build apk --release          # 发行 APK
flutter build appbundle --release    # AAB
flutter build ipa --release          # iOS（需在 Xcode 配置签名）
```

## 3. 调试参数（Dart Define）

以下参数仅用于本地调试和截图，**Release 构建不会携带对应行为**：

| 参数 | 所在位置 | 作用 |
| --- | --- | --- |
| `HB_SEED_ADDRESS` / `HB_SEED_USER` / `HB_SEED_PASS` | `lib/core/providers.dart` | 启动时自动登录并预置一台服务器 |
| `HB_START_PAGE` | `lib/ui/shell/app_shell.dart` | 启动后直达指定页面（见下表） |
| `HB_MONITOR_RANGE` | `lib/ui/pages/monitor_page.dart` | 监控页初始区间，取值 `1h`（默认）/`3h`/`24h`/`7d`/`30d` |
| `HB_OPEN_CONFIG` | `lib/ui/widgets/container_sheet.dart` | 打开容器详情后自动弹出配置面板，取值 `env`（环境变量）/`binds`（挂载） |
| `HB_PROVISION_HOST` / `HB_PROVISION_SSH_PASS` / `HB_PROVISION_PANEL_PORT` / `HB_PROVISION_ADMIN_PASS` / `HB_PROVISION_SERVICE` / `HB_PROVISION_AUTO` | `lib/ui/pages/provision_page.dart` | 预填远程装机表单；`HB_PROVISION_AUTO` 非空时自动开始 |

`HB_START_PAGE` 可选值：

`settings` · `system` · `audit` · `alertHistory` · `domainLog` · `domains` · `monitor` · `containers` · `assistant` · `notifications` · `backup` · `account` · `provision` · `ai` · `project` · `files` · `exec`

其中 `project` 会打开第一个项目的画布；`files`、`exec` 分别直接打开项目文件页与容器执行命令抽屉。

示例：

```bash
flutter run \
  --dart-define=HB_SEED_ADDRESS=https://panel.hostbox.virtheart.com \
  --dart-define=HB_SEED_USER=admin \
  --dart-define=HB_SEED_PASS='your-password' \
  --dart-define=HB_START_PAGE=assistant
```

## 4. 代码结构与新增内容的约定

目录职责详见 [ARCHITECTURE.md](ARCHITECTURE.md)。

### 4.1 新增一个接口

1. 在 `lib/core/models.dart` 增加/扩展模型，提供 `fromJson`（不可变类 + `final` 字段）。
2. 在 `lib/core/api.dart` 的 `HostboxApi` 中添加方法，路径相对 `/api/v1`，返回已解析的模型。
3. 错误统一交给 `_send` 抛出的 `ApiException`；调用方用 `isAuth` 区分鉴权失败与网络失败。
4. 需要跨页共享的数据，在 `providers.dart` 里增加 provider，并在服务器切换时随 `apiProvider` 自动重建。
5. 若有纯逻辑（解析、校验、图操作），尽量拆成不依赖 Flutter 的函数，放到 `lib/core/` 并补单测。

### 4.2 新增一个页面

1. 在 `lib/ui/pages/` 下建 `<name>_page.dart`，页面组件继承 `StatefulWidget` / `ConsumerStatefulWidget`；统一用 `PageScaffold` 或 `TabPage` 包标题区与刷新。
2. 颜色、图标、图片分别从 `AppColors`、`AppIcons`、`AppAssets` 取，不要写裸色值。
3. 加载态使用 `skeletons.dart` 中对应骨架屏；空态和离线态使用 `placeholder_view.dart` / `server_offline.dart`。
4. 轻提示用 `AppToast.show`，确认操作统一走 `AppDialogs`。
5. 需要直达或截图验证时，在 `app_shell.dart` 的 `_startPage` 分支里加一个 key。

### 4.3 新增 / 调整底部 Tab

只改 `lib/ui/navigation/app_tab.dart` 里的 `AppTab` 枚举（标签、图标、`activeIcon`、`page`），底栏 `AppBottomBar`、页面栈与 `PinholeSwitcher` 的顺序会自动跟随。AI 按钮不属于 Tab，它在 `app_shell.dart` 与 `app_bottom_bar.dart` 中单独处理。

### 4.4 画布与手势

- 画布交互逻辑（命中检测、连接规则、快照）放在 `lib/core/project_graph_ops.dart`，页面层只处理手势、绘制、动画与撤销/重做栈（最多 50 步）。
- 画布与 Web 控制台读写同一份项目图定义，改动连接规则前先确认与服务端 `PUT /projects/{id}/graph`、`PUT /projects/{id}/compose` 的格式一致。

### 4.5 代码风格

- 静态检查配置为 `package:flutter_lints/flutter.yaml`（见 `analysis_options.yaml`），提交前确保 `flutter analyze` 无告警。
- 缩进 2 空格，单文件保持内聚；模型字段一律 `final`，构造参数用命名参数。
- 注释用中文，说明「为什么这样做」而不是复述代码。
- 新增依赖需评估包体与维护状态，并在 PR 描述里说明用途；字体等大资源放入 `assets/` 并在 `pubspec.yaml` 登记。

## 5. 测试

```bash
flutter analyze
flutter test
```

- 当前 11 个测试文件、38 条用例，列表与覆盖点见 [ARCHITECTURE.md](ARCHITECTURE.md#9-测试策略)。
- 测试通过 `ProviderScope(overrides: [...])` 注入假的 `apiProvider` / provider，不访问真实服务器。
- Widget 测试使用固定测试宽度（如 320 / 360 px）验证窄屏不溢出，新增页面建议同步补一条最小渲染用例。
- 纯逻辑（画布、装机、版本、模型解析）直接写单元测试，不依赖 `WidgetTester`。
- 注意：在本机部分 Flutter 版本下 `flutter test` 全部用例通过后，测试进程可能不自动退出（日志已出现 `All tests passed!`）；此时手动结束 `flutter_tools.snapshot test` / `flutter_tester` 进程即可，不影响测试结果。

### CI

`.github/workflows/ci.yml` 在 push 到 `main` 以及 Pull Request 时触发：

1. 安装 Flutter 3.50.2（stable）
2. `flutter pub get`
3. `flutter analyze`
4. `flutter build apk --debug`

提交前在本地至少跑通 `flutter analyze` 与 `flutter test`；改动原生配置或依赖时建议本地补一次 `flutter build apk --debug`。

## 6. 真机截图（preview/）

`preview/` 下的截图是 README 与发布页使用的正式素材，全部为**真机实拍**（1440 × 3200），请勿用 Widget 测试生成图或模拟器图替换：

1. 真机安装当前分支的调试包并登录一台有内容的测试服务器（至少 1 个项目、若干容器、已装应用与通知）。
2. 按页面顺序逐页截图，覆盖：`home`、`home_scrolled`、`projects`、`project_canvas`、`containers`、`monitor`、`assistant`、`app_store`、`images`、`settings`、`servers`、`notifications`。
3. 文件名与 README 中引用保持一致，输出为 PNG，不要裁切状态栏或做压缩。
4. 截图前确认页面加载完成、没有骨架屏 / 报错提示，且不要包含真实密钥或敏感信息。

## 7. 提交规范

- 提交信息沿用现有风格：`feat(app): 中文描述`、`fix(app): 中文描述`、`fix: 中文描述`，一行说清改了什么。
- 一个提交只做一件事；文档与截图更新单独提交（如 `docs: 补充 README 与开发文档，替换为真机截图`）。
- 分支：`main` 为发布分支，CI 会在 push 时运行；较大的功能建议从 `main` 切出特性分支并通过 PR 合并。
- 不要提交 `build/`、IDE 配置、签名文件与任何真实账号密码。

## 8. 常见问题

- **没有服务器页面怎么办**：清空应用数据或卸载重装，重新进入后按引导添加服务器；调试时可用 `HB_SEED_*` 自动预置。
- **一直提示登录过期**：令牌 7 天有效，App 会在不足 2 天时自动续期；若服务端重置了管理员密码或吊销了会话，需要编辑服务器重新输入密码。
- **真机找不到设备**：确认已开启开发者选项与无线调试，`adb devices` 能看到设备后再运行 `flutter run`；小米设备需额外允许「USB 安装」与「USB 调试（安全设置）」。
- **构建 iOS 失败**：先在 Xcode 打开 `ios/Runner.xcworkspace` 配置签名团队，再执行 `flutter build ipa --release`。