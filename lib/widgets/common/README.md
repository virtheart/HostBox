# 通用组件库

本目录包含项目中可复用的通用组件，避免代码重复，提高开发效率。

## 📦 组件列表

### 1. BreathingDot（呼吸灯组件）
**文件**: `breathing_dot.dart`

用于显示运行状态的动态指示器，包含中心圆点和三层连续扩散的波纹效果。

**使用示例：**
```dart
BreathingDot(
  color: AppColors.green,
  size: 6,
)
```

**参数：**
- `color`: 颜色（必需）
- `size`: 圆点大小（默认 6.0）

---

### 2. StatusBadge（状态标签组件）
**文件**: `status_badge.dart`

用于显示运行状态，支持呼吸灯效果。提供多个工厂构造函数。

**使用示例：**
```dart
// 运行中状态（带呼吸灯）
StatusBadge.running()

// 已停止状态
StatusBadge.stopped()

// 已创建状态
StatusBadge.created()

// 已暂停状态
StatusBadge.paused()

// 自定义状态
StatusBadge(
  text: '自定义',
  color: AppColors.blue,
  useBreathing: false,
  showBackground: true,
)
```

**参数：**
- `text`: 状态文字（必需）
- `color`: 状态颜色（必需）
- `useBreathing`: 是否使用呼吸灯效果（默认 false）
- `dotSize`: 圆点大小（默认 6.0）
- `fontSize`: 文字大小（默认 13.0）
- `showBackground`: 是否显示圆角背景（默认 false）

---

### 3. PageHeader（页面头部组件）
**文件**: `page_header.dart`

通用页面头部，包含返回按钮、标题和副标题。

**使用示例：**
```dart
PageHeader(
  title: '容器列表',
  subtitle: '共 10 个容器',
  onBack: () => Navigator.pop(context),
  trailing: IconButton(
    icon: Icon(Icons.settings),
    onPressed: () {},
  ),
)
```

**参数：**
- `title`: 标题（必需）
- `subtitle`: 副标题（可选）
- `onBack`: 自定义返回操作（可选，默认 pop）
- `trailing`: 右侧操作按钮（可选）

---

### 4. EmptyState（空状态组件）
**文件**: `empty_state.dart`

用于显示列表为空时的提示信息。

**使用示例：**
```dart
EmptyState(
  icon: Icons.inventory_2_outlined,
  message: '暂无容器',
  description: '容器将在这里显示',
  action: ElevatedButton(
    onPressed: () {},
    child: Text('创建容器'),
  ),
)
```

**参数：**
- `icon`: 图标（必需）
- `message`: 提示文字（必需）
- `description`: 描述文字（可选）
- `iconSize`: 图标大小（默认 64.0）
- `action`: 操作按钮（可选）

---

### 5. AnimatedListItem（动画列表项包装器）
**文件**: `animated_list_item.dart`

为列表项添加进入动画（淡入+上滑）。

**使用示例：**
```dart
ListView.builder(
  itemCount: items.length,
  itemBuilder: (context, index) {
    return AnimatedListItem(
      index: index,
      animation: _animationController,
      maxAnimatedItems: 5,  // 只对前5项应用动画
      child: YourItemWidget(),
    );
  },
)
```

**参数：**
- `index`: 列表项索引（必需）
- `animation`: 动画控制器（必需）
- `child`: 子组件（必需）
- `delayFactor`: 延迟系数（默认 0.15）
- `maxAnimatedItems`: 最大动画项数（默认 5）

---

## 📖 统一导入

使用 `index.dart` 统一导入所有组件：

```dart
import 'package:dokploy/widgets/common/index.dart';
```

---

## 🎯 已重构的页面

以下页面已完成组件化重构：

### ✅ 容器列表页 (`lib/views/containers/`)
- **主页面**: `containers_page.dart` (123 行)
- **子组件**: `widgets/container_card.dart`
- **使用组件**: PageHeader, EmptyState, AnimatedListItem, StatusBadge

### ✅ 部署列表页 (`lib/views/deployments/`)
- **主页面**: `deployments_page.dart` (125 行)
- **子组件**: `widgets/deployment_card.dart`
- **使用组件**: PageHeader, EmptyState, AnimatedListItem, StatusBadge

### ✅ 项目列表页 (`lib/views/projects/`)
- **主页面**: `projects_page.dart` (137 行)
- **子组件**: `widgets/project_grid_item.dart`
- **使用组件**: PageHeader, EmptyState, AnimatedListItem, StatusBadge

### ✅ 应用管理页 (`lib/views/apps/`)
- **主页面**: `apps_page.dart` (174 行)
- **子组件**: `widgets/app_card.dart`
- **使用组件**: EmptyState, StatusBadge
- **功能**: 搜索、筛选、操作菜单

### ✅ 数据库管理页 (`lib/views/databases/`)
- **主页面**: `databases_page.dart` (204 行)
- **子组件**: `widgets/database_card.dart`
- **使用组件**: EmptyState, StatusBadge
- **功能**: 类型标签筛选、快捷操作按钮

### ✅ 监控页 (`lib/views/monitor/`)
- **主页面**: `monitor_page.dart` (181 行)
- **子组件**: 
  - `widgets/metric_card.dart` - 监控指标卡片
  - `widgets/server_overview_card.dart` - 服务器概览卡片
- **使用组件**: StatusBadge
- **功能**: 实时监控、容器统计

---

## 🚀 待重构的页面

以下页面建议继续组件化：

1. **首页** (`lib/views/home/home_page.dart`) - 1049 行 ⚠️
   - 可提取：服务器状态卡片、快捷操作按钮、部署项、项目网格项等
   - 优先级：⭐⭐⭐⭐⭐（代码量最大，最需要重构）

2. **个人中心** (`lib/views/profile/profile_page.dart`)
   - 可提取：用户卡片、统计卡片、设置项等
   - 优先级：⭐⭐⭐

---

## 💡 组件化最佳实践

1. **单一职责**：每个组件只做一件事
2. **参数化配置**：通过参数控制组件行为，而非硬编码
3. **状态管理**：优先使用 StatelessWidget，只在必要时使用 StatefulWidget
4. **文档完整**：每个组件都应有清晰的文档和使用示例
5. **命名规范**：组件名称应清晰表达其功能
6. **目录结构**：
   ```
   lib/views/
   ├── feature_name/
   │   ├── feature_page.dart      # 主页面
   │   └── widgets/                # 该功能专属的组件
   │       ├── component1.dart
   │       └── component2.dart
   ```

---

## 📝 组件开发指南

### 创建新组件

1. 在 `lib/widgets/common/` 创建新文件
2. 实现组件逻辑
3. 添加文档注释
4. 在 `index.dart` 中导出
5. 更新本 README

### 组件模板

```dart
import 'package:flutter/material.dart';
import '../../config/app_colors.dart';

/// 组件说明
/// 
/// 详细描述组件的用途
class YourComponent extends StatelessWidget {
  /// 参数说明
  final String param1;
  
  const YourComponent({
    super.key,
    required this.param1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // 组件实现
    );
  }
}
```

---

## 📊 重构成果统计

| 项目 | 数量 | 说明 |
|-----|------|------|
| 通用组件 | 5 个 | BreathingDot, StatusBadge, PageHeader, EmptyState, AnimatedListItem |
| 已重构页面 | 6 个 | 容器、部署、项目、应用、数据库、监控 |
| 专属组件 | 8 个 | 各页面的卡片组件 |
| 代码简化 | ~40% | 主页面代码量平均减少 40% |

### 代码量对比（示例）

| 页面 | 重构前 | 重构后 | 减少 |
|-----|--------|--------|------|
| ContainersPage | ~574 行 | 123 行 | 78% ⬇️ |
| DeploymentsPage | ~401 行 | 125 行 | 69% ⬇️ |
| ProjectsPage | ~390 行 | 137 行 | 65% ⬇️ |

---

## 🎉 组件化优势

1. **代码复用** - 呼吸灯、状态标签等组件在多个页面中复用
2. **易于维护** - 组件独立，修改影响范围小
3. **一致性** - 统一的设计规范和交互体验
4. **可测试** - 组件独立可测试
5. **协作友好** - 清晰的文件结构，团队开发更高效

---

## 🔄 版本历史

- **v1.1.0** (2025-10-29): 完成应用、数据库、监控页面的组件化重构，新增 5 个专属组件
- **v1.0.0** (2025-10-29): 创建通用组件库，完成 5 个基础组件和 3 个页面的重构

