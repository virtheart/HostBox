# 设置与管理功能实现文档

本文档记录了在 Dokploy Mobile 应用中实现的设置与管理相关功能。

## 实现的功能

### 1. 主题设置 (Theme Settings)
**页面路径**: `/theme-settings`  
**文件**: `lib/views/settings/theme_settings_page.dart`

**功能特点**:
- 支持三种主题模式：
  - 跟随系统（自动）
  - 浅色主题
  - 深色主题
- 使用 `SharedPreferences` 持久化保存用户的主题选择
- 美观的卡片式选项布局，选中状态有明显的视觉反馈
- 主题切换时有成功提示
- 完全国际化支持（中英文）

**技术实现**:
- `ThemeSettingsController`: 管理主题状态和持久化
- 使用 `Get.changeThemeMode()` 动态切换主题
- 响应式UI更新（Obx）

---

### 2. 帮助中心 (Help Center)
**页面路径**: `/help-center`  
**文件**: `lib/views/settings/help_center_page.dart`

**功能特点**:
- 欢迎卡片，带渐变背景和阴影效果
- 分为三个区块：
  - **快速开始**: 入门指南、完整文档
  - **社区支持**: Discord 社区、GitHub 仓库
  - **常见问题**: 可展开的 FAQ 列表
- 所有链接都可点击，使用 `url_launcher` 在外部浏览器打开
- 美观的图标和配色方案
- 完全国际化支持

**技术实现**:
- 使用 `url_launcher` 包打开外部链接
- `ExpansionTile` 实现可展开的 FAQ 列表
- 渐变背景和阴影效果增强视觉效果

---

### 3. 关于页面 (About)
**页面路径**: `/about`  
**文件**: `lib/views/settings/about_page.dart`

**功能特点**:
- 应用Logo展示（带渐变背景和阴影）
- 自动读取应用版本号和构建号（通过 `package_info_plus`）
- 三个信息区块：
  - **项目信息**: GitHub、文档、官网链接
  - **社区链接**: Discord、GitHub
  - **法律信息**: 开源许可、隐私政策
- 版权信息展示
- 所有链接可点击跳转
- 完全国际化支持

**技术实现**:
- 使用 `package_info_plus` 获取应用版本信息
- 美观的卡片布局和信息区块设计
- 渐变Logo效果

---

### 4. 证书管理 (Certificates)
**页面路径**: `/certificates`  
**文件**: 
- `lib/views/settings/certificates_page.dart`
- `lib/views/settings/certificates_controller.dart`
- `lib/services/certificate_service.dart`

**功能特点**:
- 显示所有 SSL/TLS 证书列表
- 支持删除证书（带确认对话框）
- 显示证书创建时间
- 自动续期标识
- 空状态提示（当没有证书时）
- 下拉刷新
- 完全国际化支持

**API 接口**:
- `GET /certificates.all` - 获取所有证书
- `GET /certificates.one` - 获取单个证书详情
- `POST /certificates.create` - 创建证书
- `POST /certificates.remove` - 删除证书

**技术实现**:
- `CertificateService`: 封装所有证书相关的 API 调用
- `CertificatesController`: 管理证书列表状态和操作
- 响应式列表更新
- 优雅的空状态展示

---

### 5. 集群管理 (Cluster)
**页面路径**: `/cluster-manage`  
**文件**: 已存在，无需修改

**功能特点**:
- 显示 Swarm 集群节点列表
- 生成 Worker 和 Manager 加入命令
- 复制命令到剪贴板
- 节点状态显示
- 完全集成到设置页面

---

### 6. 镜像仓库管理 (Docker Registry)
**页面路径**: `/registry`  
**文件**: 
- `lib/views/settings/registry_page.dart`
- `lib/views/settings/registry_controller.dart`
- `lib/services/registry_service.dart`

**功能特点**:
- 显示所有 Docker 镜像仓库列表
- 支持删除镜像仓库（带确认对话框）
- 显示仓库URL和用户名
- 根据仓库类型显示不同的图标和颜色（Docker、GitHub、GitLab等）
- 空状态提示
- 下拉刷新
- 完全国际化支持

**API 接口**:
- `GET /registry.all` - 获取所有镜像仓库
- `GET /registry.one` - 获取单个仓库详情
- `POST /registry.create` - 创建镜像仓库
- `POST /registry.update` - 更新镜像仓库
- `POST /registry.remove` - 删除镜像仓库
- `POST /registry.testRegistry` - 测试仓库连接

**技术实现**:
- `RegistryService`: 封装所有镜像仓库相关的 API 调用
- `RegistryController`: 管理仓库列表状态和操作
- 智能的图标和颜色映射
- 响应式UI更新

---

## 国际化支持

所有新增功能都完全支持国际化，翻译文件位于：
- `lib/translations/modules/settings_translations.dart`

支持的语言：
- 简体中文 (zh_CN)
- English (en_US)

翻译键命名规范：
- `theme_*` - 主题设置相关
- `help_*` - 帮助中心相关
- `faq_*` - 常见问题相关
- `about_*` - 关于页面相关
- `cert_*` - 证书管理相关
- `registry_*` - 镜像仓库相关

---

## 路由配置

所有新增页面已在 `lib/main.dart` 中注册路由：

```dart
GetPage(name: '/theme-settings', page: () => const ThemeSettingsPage()),
GetPage(name: '/help-center', page: () => const HelpCenterPage()),
GetPage(name: '/about', page: () => const AboutPage()),
GetPage(name: '/certificates', page: () => const CertificatesPage()),
GetPage(name: '/registry', page: () => const RegistryPage()),
GetPage(name: '/cluster-manage', page: () => const ClusterManagePage()),
```

---

## 依赖包

新增的依赖包：
- `package_info_plus: ^8.1.2` - 用于获取应用版本信息

已有的依赖包（复用）：
- `url_launcher: ^6.3.1` - 用于打开外部链接
- `shared_preferences: ^2.3.3` - 用于持久化存储

---

## 设计特点

### UI/UX 设计
1. **一致的视觉风格**
   - 所有页面使用统一的卡片设计
   - 圆角、阴影、间距保持一致
   - 配色方案遵循应用主题

2. **交互反馈**
   - 点击效果（InkWell ripple）
   - 加载状态指示
   - 操作成功/失败的 Snackbar 提示
   - 删除操作的确认对话框

3. **信息架构**
   - 清晰的区块划分
   - 重要信息突出显示
   - 合理的信息层级

4. **响应式布局**
   - 适配不同屏幕尺寸
   - 使用 Obx 实现响应式更新
   - 流畅的动画过渡

### 代码架构
1. **MVC 模式**
   - View: 纯UI展示
   - Controller: 业务逻辑和状态管理
   - Service: API 调用封装

2. **状态管理**
   - 使用 GetX 的响应式状态管理
   - 清晰的状态定义和更新

3. **错误处理**
   - 所有 API 调用都有 try-catch
   - 用户友好的错误提示
   - 加载状态的正确处理

4. **代码复用**
   - 提取公共组件
   - 统一的样式常量
   - 模块化的服务层

---

## 测试建议

1. **功能测试**
   - 测试所有页面的正常访问
   - 测试主题切换并重启应用验证持久化
   - 测试所有外部链接是否可正常打开
   - 测试证书和镜像仓库的增删操作

2. **国际化测试**
   - 切换语言后检查所有文本是否正确翻译
   - 检查不同语言下的布局是否正常

3. **边界情况测试**
   - 空列表状态
   - 网络错误情况
   - 删除操作取消
   - 长文本的显示

---

## 后续优化建议

1. **功能增强**
   - 添加证书上传功能（目前仅提示"即将推出"）
   - 添加镜像仓库创建功能（目前仅提示"即将推出"）
   - 集成更多的帮助文档内容

2. **性能优化**
   - 实现证书和仓库列表的分页加载
   - 添加本地缓存减少API调用

3. **用户体验**
   - 添加搜索和筛选功能
   - 支持批量操作
   - 添加更多的动画效果

---

## 总结

本次实现完成了以下6个设置与管理页面：
1. ✅ 主题设置
2. ✅ 帮助中心
3. ✅ 关于页面
4. ✅ 证书管理
5. ✅ 集群管理（已存在，完善集成）
6. ✅ 镜像仓库管理

所有功能都：
- 符合整体 UI 设计风格
- 遵循应用架构模式
- 完全国际化
- 响应式交互
- 错误处理完善

代码质量：
- 无 Lint 错误
- 代码结构清晰
- 注释完善
- 易于维护和扩展

