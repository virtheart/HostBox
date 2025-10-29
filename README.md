# Dokploy Mobile

一款基于 Flutter 开发的 Dokploy 移动端管理应用，让您随时随地管理和监控您的 Dokploy 部署。

## 📱 产品简介

Dokploy Mobile 是 Dokploy 平台的官方移动客户端，为您提供便捷的移动端部署管理体验。通过移动设备，您可以轻松管理应用程序、数据库、容器、域名等资源，实时监控部署状态，执行部署操作，随时随地掌控您的云基础设施。

## ✨ 主要功能

- 🚀 **应用管理** - 创建、部署、管理应用程序
- 🗄️ **数据库服务** - 管理 MySQL、PostgreSQL、Redis、MongoDB、MariaDB 等数据库
- 🐳 **容器管理** - 查看和管理 Docker 容器
- 🌐 **域名管理** - 配置和管理自定义域名
- 📊 **实时监控** - 查看服务器和容器监控指标
- 🔐 **安全认证** - API 密钥安全配置
- 📦 **部署管理** - 查看部署历史，执行部署操作
- 🔔 **通知集成** - 集成多种通知渠道

## 🛠️ 技术栈

- **Flutter** - 跨平台移动应用框架
- **Dio** - 强大的 HTTP 客户端，用于 API 请求
- **GetX** - 状态管理和路由管理
- **flutter_dotenv** - 环境变量配置管理

## 📋 系统要求

- Flutter SDK: ^3.9.2
- Dart SDK: ^3.9.2
- Android: API 21+
- iOS: 12.0+

## 🚀 快速开始

### 安装依赖

```bash
flutter pub get
```

### 配置环境变量

1. 复制环境变量模板文件：
```bash
cp .env.example .env
```

2. 编辑 `.env` 文件，填入您的 Dokploy API 配置：
```env
DOKPLOY_API_URL=https://panel.virtheart.com/api
DOKPLOY_API_KEY=your_api_key_here
```

> ⚠️ **重要提示**：请确保您的 `.env` 文件已添加到 `.gitignore` 中，避免泄露 API 密钥。

### 运行应用

```bash
# 开发模式运行
flutter run

# Android 构建
# 构建通用 APK（包含所有架构，体积较大）
flutter build apk

# 构建 ARM64 正式版 APK（推荐，体积小，适用于现代设备）
flutter build apk --release --target-platform android-arm64

# 构建分架构 APK（推荐用于分发）
flutter build apk --split-per-abi

# 构建 App Bundle（用于 Google Play 上传）
flutter build appbundle

# iOS 构建
# Debug 版本
flutter build ios --debug

# Release 版本
flutter build ios --release
```

## 📖 API 文档

本项目基于 Dokploy API，完整的 API 文档可参考：
- [Dokploy API 文档](https://dokploy.apifox.cn/)
- [Dokploy 官方文档](https://docs.dokploy.com/docs/api)

## 🔑 API 密钥获取

1. 登录您的 Dokploy 控制面板
2. 前往设置页面
3. 生成或复制您的 API 密钥
4. 将 API 密钥配置到 `.env` 文件中

## 📁 项目结构

```
lib/
  ├── main.dart          # 应用入口
  ├── config/            # 配置文件
  ├── services/          # API 服务层
  ├── controllers/       # GetX 控制器（状态管理）
  ├── models/            # 数据模型
  ├── views/             # 页面视图
  └── utils/             # 工具类
```

## 🔒 安全说明

- 所有敏感信息（API 密钥、URL 等）均通过 `.env` 文件配置
- `.env` 文件已被添加到 `.gitignore`，不会提交到版本控制
- 请勿在代码中硬编码任何敏感信息
- 生产环境请使用安全的密钥管理方案

## 📝 许可证

本项目为私有项目，不对外发布。

## 🤝 贡献

欢迎提交 Issue 和 Pull Request。

## 📞 支持

如有问题或建议，请通过以下方式联系：
- 提交 GitHub Issue
- 发送邮件至技术支持

---

**Dokploy Mobile** - 让部署管理更简单 📱✨

