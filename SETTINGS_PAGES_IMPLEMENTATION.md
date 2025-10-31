# 设置页面实现文档

本文档说明了已实现的设置与管理相关页面和功能。

## 已实现的页面

### 1. 主题设置 (Theme Settings)
**文件路径**: `lib/views/settings/theme_settings_page.dart`

**功能特性**:
- 浅色/深色主题切换
- 跟随系统主题
- 主题色预览
- 精美的渐变卡片设计
- 实时预览效果

**使用的组件**:
- 主题模式选择器
- 颜色预览芯片
- 渐变背景卡片

**国际化支持**: ✅
- 中文 (zh_CN)
- 英文 (en_US)

---

### 2. 帮助中心 (Help Center)
**文件路径**: `lib/views/settings/help_center_page.dart`

**功能特性**:
- 搜索帮助文档
- 快速链接到官方资源
- 常见问题 (FAQ)
- 联系支持团队
- 外部链接跳转

**快速链接**:
- 📚 使用文档
- 📝 API 文档
- 💬 Discord 社区
- 🎥 视频教程

**FAQ 主题**:
- 部署失败处理
- SSL 证书配置
- Docker 容器启动问题
- 数据库备份方法

**国际化支持**: ✅

---

### 3. 关于页面 (About)
**文件路径**: `lib/views/settings/about_page.dart`

**功能特性**:
- 显示 Dokploy 版本信息
- 产品介绍和说明
- 开源协议信息
- 相关链接集合
- 版权信息

**外部链接**:
- 🌐 官方网站
- 💻 GitHub 仓库
- 💬 Discord 社区
- 🐦 Twitter/X

**API 集成**:
- `SettingsService.getDokployVersion()` - 获取版本号

**国际化支持**: ✅

---

### 4. 证书管理 (Certificates Management)
**文件路径**: 
- `lib/views/settings/certificates_page.dart` (页面)
- `lib/views/settings/certificates_controller.dart` (控制器)
- `lib/services/certificate_service.dart` (服务)
- `lib/models/certificate_model.dart` (模型)

**功能特性**:
- 查看所有 SSL 证书
- 添加新证书
- 删除证书
- 证书自动续期配置
- 下拉刷新
- 证书路径复制

**API 端点**:
- `GET /certificates.all` - 获取所有证书
- `GET /certificates.one` - 获取单个证书
- `POST /certificates.create` - 创建证书
- `POST /certificates.remove` - 删除证书

**表单字段**:
- 证书名称
- 证书内容 (PEM 格式)
- 私钥内容 (PEM 格式)
- 自动续期选项

**国际化支持**: ✅

---

### 5. 集群管理 (Cluster Management)
**文件路径**: 
- `lib/views/cluster/cluster_manage_page.dart` (已存在)
- `lib/views/cluster/cluster_manage_controller.dart` (已存在)
- `lib/services/cluster_service.dart` (已存在)

**功能特性**:
- 查看 Swarm 节点列表
- 生成 Worker 节点加入命令
- 生成 Manager 节点加入命令
- 复制加入命令
- 节点状态显示
- Leader 节点标识

**API 端点**:
- `GET /cluster.getNodes` - 获取节点列表
- `GET /cluster.addWorker` - 获取 Worker 加入命令
- `GET /cluster.addManager` - 获取 Manager 加入命令
- `POST /cluster.removeWorker` - 移除 Worker 节点

**国际化支持**: ✅ (SwarmTranslations)

---

### 6. 镜像仓库 (Docker Registry)
**文件路径**: 
- `lib/views/settings/registry_page.dart` (页面)
- `lib/views/settings/registry_controller.dart` (控制器)
- `lib/services/registry_service.dart` (服务)
- `lib/models/registry_model.dart` (模型)

**功能特性**:
- 查看所有镜像仓库
- 添加新仓库
- 更新仓库配置
- 删除仓库
- 测试仓库连接
- 下拉刷新

**API 端点**:
- `GET /registry.all` - 获取所有仓库
- `GET /registry.one` - 获取单个仓库
- `POST /registry.create` - 创建仓库
- `POST /registry.update` - 更新仓库
- `POST /registry.remove` - 删除仓库
- `POST /registry.testRegistry` - 测试连接

**表单字段**:
- 仓库名称
- 仓库地址
- 用户名
- 密码 (带显示/隐藏切换)
- 镜像前缀 (可选)
- 仓库类型

**国际化支持**: ✅

---

## 技术实现细节

### 架构设计
采用 **GetX** 状态管理架构：
- **Page** - UI 展示层
- **Controller** - 业务逻辑和状态管理
- **Service** - API 调用封装
- **Model** - 数据模型

### UI/UX 设计规范

#### 颜色系统
使用 `AppColors` 统一配色：
- **Primary**: `#1677FF` (主色)
- **Success**: `#52C41A` (成功/绿色)
- **Error**: `#F5222D` (错误/红色)
- **Warning**: `#FA8C16` (警告/橙色)
- **Geek Blue**: `#2F54EB` (极客蓝)
- **Purple**: `#722ED1` (紫色)

#### 组件风格
- **圆角半径**: 12px (卡片), 8px (按钮)
- **阴影**: 轻微的 box-shadow，透明度 0.05-0.1
- **间距**: 16px (标准), 12px (紧凑), 24px (松散)
- **字体大小**: 
  - 标题: 18-20px (Bold)
  - 正文: 14-15px (Regular)
  - 辅助: 12-13px (Regular)
  - 小字: 11px (Regular)

#### 交互反馈
- **加载状态**: CircularProgressIndicator
- **空状态**: 统一的空状态设计 (图标 + 文字 + 操作按钮)
- **成功/失败提示**: Get.snackbar 带颜色标识
- **下拉刷新**: RefreshIndicator

### 国际化

所有翻译文本存放在:
- `lib/translations/modules/settings_translations.dart`

支持语言:
- 🇨🇳 简体中文 (zh_CN)
- 🇺🇸 英语 (en_US)

翻译键命名规范:
- `{feature}_{element}` - 例如: `cert_add_title`
- `{feature}_{action}_{status}` - 例如: `registry_create_success`

### API 客户端

使用统一的 `ApiClient` (基于 Dio):
- 自动添加认证头
- 统一的错误处理
- 请求/响应拦截

### 错误处理

统一的错误处理策略:
```dart
try {
  final result = await service.method();
  // 成功处理
} catch (e) {
  Get.snackbar(
    'common_error'.tr,
    'specific_error_message'.tr,
    backgroundColor: AppColors.red.withValues(alpha: 0.1),
    colorText: AppColors.red,
  );
}
```

---

## 文件结构

```
lib/
├── models/
│   ├── certificate_model.dart          # 证书数据模型
│   └── registry_model.dart             # 镜像仓库数据模型
├── services/
│   ├── certificate_service.dart        # 证书管理服务
│   ├── registry_service.dart           # 镜像仓库服务
│   ├── cluster_service.dart            # 集群管理服务 (已存在)
│   └── settings_service.dart           # 设置服务 (已扩展)
├── views/
│   ├── settings/
│   │   ├── theme_settings_page.dart    # 主题设置页面
│   │   ├── help_center_page.dart       # 帮助中心页面
│   │   ├── about_page.dart             # 关于页面
│   │   ├── certificates_page.dart      # 证书管理页面
│   │   ├── certificates_controller.dart # 证书控制器
│   │   ├── registry_page.dart          # 镜像仓库页面
│   │   └── registry_controller.dart    # 镜像仓库控制器
│   └── cluster/
│       ├── cluster_manage_page.dart    # 集群管理页面 (已存在)
│       └── cluster_manage_controller.dart # 集群控制器 (已存在)
└── translations/
    ├── app_translations.dart           # 主翻译文件 (已更新)
    └── modules/
        └── settings_translations.dart  # 设置页面翻译
```

---

## 如何使用

### 导航到页面

```dart
// 主题设置
Get.to(() => const ThemeSettingsPage());

// 帮助中心
Get.to(() => const HelpCenterPage());

// 关于
Get.to(() => const AboutPage());

// 证书管理
Get.to(() => const CertificatesPage());

// 镜像仓库
Get.to(() => const RegistryPage());

// 集群管理
Get.to(() => const ClusterManagePage());
```

### 在 Profile 页面中集成

这些页面应该在 Profile 页面的"设置与管理"部分中链接：

```dart
_buildSettingItem(
  icon: Icons.palette_outlined,
  title: 'settings_theme'.tr,
  onTap: () => Get.to(() => const ThemeSettingsPage()),
),
_buildSettingItem(
  icon: Icons.help_outline,
  title: 'settings_help'.tr,
  onTap: () => Get.to(() => const HelpCenterPage()),
),
_buildSettingItem(
  icon: Icons.info_outline,
  title: 'settings_about'.tr,
  onTap: () => Get.to(() => const AboutPage()),
),
_buildSettingItem(
  icon: Icons.security,
  title: 'settings_certificates'.tr,
  onTap: () => Get.to(() => const CertificatesPage()),
),
_buildSettingItem(
  icon: Icons.inventory_2_outlined,
  title: 'settings_registry'.tr,
  onTap: () => Get.to(() => const RegistryPage()),
),
_buildSettingItem(
  icon: Icons.dns,
  title: 'settings_cluster'.tr,
  onTap: () => Get.to(() => const ClusterManagePage()),
),
```

---

## 依赖项

所有必需的依赖项已存在于 `pubspec.yaml`:
- ✅ `get` - 状态管理和路由
- ✅ `dio` - HTTP 客户端
- ✅ `url_launcher` - 打开外部链接
- ✅ `shared_preferences` - 本地存储

---

## 测试建议

### 功能测试
1. **主题设置**: 测试浅色/深色主题切换
2. **帮助中心**: 测试外部链接跳转，FAQ 展开/收起
3. **关于页面**: 测试版本号加载，外部链接
4. **证书管理**: 测试 CRUD 操作，刷新功能
5. **镜像仓库**: 测试 CRUD 操作，密码显示/隐藏
6. **集群管理**: 测试节点列表，命令生成和复制

### UI 测试
- 测试不同屏幕尺寸的响应式布局
- 测试空状态显示
- 测试加载状态显示
- 测试错误提示

### 国际化测试
- 切换语言，检查所有文本是否正确翻译
- 检查长文本的布局是否正常

---

## 后续优化建议

1. **证书管理**
   - 添加证书有效期显示和到期提醒
   - 支持批量导入证书
   - 添加证书详情查看页面

2. **镜像仓库**
   - 添加镜像浏览功能
   - 支持镜像搜索
   - 添加仓库统计信息

3. **帮助中心**
   - 实现搜索功能
   - 添加更多 FAQ
   - 支持离线文档

4. **主题设置**
   - 添加更多主题色选项
   - 支持自定义主题
   - 添加字体大小调整

5. **性能优化**
   - 添加列表分页加载
   - 实现数据缓存策略
   - 优化大列表渲染

---

## 问题反馈

如有问题或建议，请:
1. 查看 Dokploy 官方文档: https://docs.dokploy.com
2. 加入 Discord 社区: https://discord.gg/dokploy
3. 提交 GitHub Issue: https://github.com/dokploy/dokploy

---

**实现日期**: 2024-10-31  
**版本**: 1.0.0  
**作者**: Dokploy Mobile Team

