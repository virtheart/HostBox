# 国际化翻译文件结构

## 📁 目录结构

```
lib/translations/
├── app_translations.dart          # 主翻译文件（自动合并所有模块）
└── modules/                       # 翻译模块目录
    ├── common_translations.dart   # 通用翻译（按钮、状态等）
    ├── navigation_translations.dart # 底部导航翻译
    ├── home_translations.dart     # 首页翻译
    ├── monitor_translations.dart  # 监控页面翻译
    ├── profile_translations.dart  # 个人中心翻译
    ├── server_translations.dart   # 服务器相关翻译
    ├── project_translations.dart  # 项目翻译
    ├── deployment_translations.dart # 部署翻译
    ├── container_translations.dart # 容器翻译
    ├── app_translations.dart      # 应用翻译
    ├── database_translations.dart # 数据库翻译
    └── language_translations.dart # 语言设置翻译
```

## 🎯 使用方法

### 1. 添加新的翻译

在对应的模块文件中添加翻译键，例如在 `home_translations.dart` 中：

```dart
class HomeTranslations {
  static const Map<String, String> zhCN = {
    'home_new_feature': '新功能',
    // ... 其他翻译
  };
  
  static const Map<String, String> enUS = {
    'home_new_feature': 'New Feature',
    // ... 其他翻译
  };
}
```

### 2. 创建新的翻译模块

如果需要为新功能创建独立的翻译模块：

1. 在 `modules/` 目录创建新文件，如 `feature_translations.dart`：

```dart
/// 新功能翻译
class FeatureTranslations {
  static const Map<String, String> zhCN = {
    'feature_key': '中文翻译',
  };
  
  static const Map<String, String> enUS = {
    'feature_key': 'English translation',
  };
}
```

2. 在 `app_translations.dart` 中导入并添加到合并列表：

```dart
import 'modules/feature_translations.dart';

// 在 _mergeTranslations 中添加
'zh_CN': _mergeTranslations([
  // ... 其他模块
  FeatureTranslations.zhCN,
]),
'en_US': _mergeTranslations([
  // ... 其他模块
  FeatureTranslations.enUS,
]),
```

### 3. 在代码中使用翻译

```dart
import 'package:get/get.dart';

// 简单翻译
Text('home_title'.tr)

// 带参数的翻译
Text('projects_count'.trParams({'count': '5'}))
```

## 📝 翻译键命名规范

### 1. 前缀规范
- `home_` - 首页相关
- `profile_` - 个人中心相关
- `monitor_` - 监控相关
- `settings_` - 设置相关
- `server_` - 服务器相关
- `action_` - 操作相关
- `msg_` - 消息提示相关
- `status_` - 状态相关
- `time_` - 时间相关

### 2. 参数占位符

GetX 使用 `@` 作为参数占位符：

```dart
// ✅ 正确
'time_hours_ago': '@count小时前'

// ❌ 错误
'time_hours_ago': '{count}小时前'
```

使用示例：
```dart
'time_hours_ago'.trParams({'count': '5'})  // 输出：5小时前
```

## 🔍 模块说明

| 模块文件 | 说明 | 翻译键数量 |
|---------|------|-----------|
| common_translations.dart | 通用词汇、按钮、状态等 | ~80 |
| navigation_translations.dart | 底部导航栏 | ~5 |
| home_translations.dart | 首页相关 | ~27 |
| monitor_translations.dart | 监控页面 | ~15 |
| profile_translations.dart | 个人中心、设置、权限 | ~70 |
| server_translations.dart | 服务器配置和状态 | ~35 |
| project_translations.dart | 项目相关 | ~4 |
| deployment_translations.dart | 部署相关 | ~8 |
| container_translations.dart | 容器相关 | ~3 |
| app_translations.dart | 应用相关 | ~4 |
| database_translations.dart | 数据库相关 | ~4 |
| language_translations.dart | 语言设置 | ~6 |

## 💡 最佳实践

1. **保持模块专注**：每个模块只包含相关功能的翻译
2. **及时更新**：添加新功能时立即添加翻译，不要遗留
3. **统一命名**：使用统一的命名规范，便于查找
4. **避免重复**：在添加新翻译键前先搜索是否已存在
5. **完整翻译**：确保中英文翻译都完整添加
6. **参数化**：对于包含动态内容的翻译使用参数占位符

## 🌍 支持的语言

- 🇨🇳 简体中文 (zh_CN) - 默认语言
- 🇺🇸 English (en_US)

## 📊 统计信息

- **总翻译键数量**: 300+
- **支持语言数**: 2
- **模块数量**: 12
- **代码行数**: 从 570 行优化到 ~50 行主文件 + 模块文件
