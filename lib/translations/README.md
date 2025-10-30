# 国际化说明

## 功能概述

Dokploy Mobile 应用支持多语言切换功能，目前支持：
- 简体中文（zh_CN）- 默认语言
- 英文（en_US）

## 使用方式

### 用户操作
1. 进入"我的"页面
2. 点击"语言设置"卡片
3. 在语言设置页面选择想要的语言
4. 语言会立即切换，无需重启应用

### 语言配置保存
- 用户选择的语言会通过 `SharedPreferences` 保存在本地
- 下次启动应用时会自动加载上次选择的语言

## 技术实现

### 核心文件
1. **lib/translations/app_translations.dart**
   - 包含所有翻译文本的键值对
   - 使用 GetX 的 Translations 系统

2. **lib/controllers/language_controller.dart**
   - 管理语言状态
   - 处理语言切换逻辑
   - 持久化语言设置

3. **lib/views/settings/language_settings_page.dart**
   - 语言设置界面
   - 显示当前语言和可选语言列表

### 添加新语言

如果需要添加新语言，请按以下步骤操作：

1. 在 `app_translations.dart` 中添加新语言的翻译：
```dart
@override
Map<String, Map<String, String>> get keys => {
  'zh_CN': { /* 简体中文翻译 */ },
  'en_US': { /* 英文翻译 */ },
  'ja_JP': { /* 日文翻译 - 新增 */ },
};
```

2. 在 `language_controller.dart` 中添加新语言选项：
```dart
final List<LanguageOption> supportedLanguages = [
  LanguageOption(
    locale: const Locale('zh', 'CN'),
    name: '简体中文',
    englishName: 'Simplified Chinese',
    flag: '🇨🇳',
  ),
  // 添加新语言
  LanguageOption(
    locale: const Locale('ja', 'JP'),
    name: '日本語',
    englishName: 'Japanese',
    flag: '🇯🇵',
  ),
];
```

### 使用翻译

在代码中使用翻译文本：

```dart
// 获取翻译文本
Text('app_name'.tr)

// 带参数的翻译（如需要）
Text('welcome_user'.trParams({'name': userName}))
```

## 注意事项

1. 所有需要显示给用户的文本都应该使用翻译键，不要硬编码中文或英文
2. 翻译键应该使用小写字母和下划线命名，如 `home_title`
3. 确保所有支持的语言都包含相同的翻译键
4. 新增翻译键时，需要在所有语言中都添加对应的翻译

## 已翻译的界面

- ✅ 底部导航栏
- ✅ 个人中心页面
- ✅ 语言设置页面
- ✅ 服务器状态卡片
- ⏳ 首页（待实现）
- ⏳ 监控页面（待实现）
- ⏳ 其他设置页面（待实现）

