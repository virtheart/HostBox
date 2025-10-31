# HostBox Mobile

一款基于 Flutter 开发的服务器管理移动端应用，让您随时随地管理和监控您的服务器、建站和域名。

## 📱 产品简介

HostBox 是一款基于 Docker 容器的移动端服务器管理平台，为您提供便捷的建站和部署管理体验。通过移动设备，您可以轻松管理应用程序、数据库、容器、域名等资源，实时监控部署状态，执行部署操作，随时随地掌控您的云基础设施。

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

2. 编辑 `.env` 文件，填入您的 HostBox API 配置：
```env
API_URL=https://your-server.com/api
API_KEY=your_api_key_here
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

本项目基于 Dokploy API 开发，支持完整的服务器管理和容器部署功能。

## 🔑 API 密钥获取

1. 登录您的服务器控制面板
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

本项目采用专有商业许可协议。被授权用户可以访问源代码并在其公司内部使用，但不得分发、不得用于其他商业用途。

**主要限制：**
- ✅ 允许：公司内部使用、源码访问、定制开发
- ❌ 禁止：向第三方分发、商业服务转售、公开发布
- 📋 需要授权：二次开发分发、集成到商业产品、提供商业服务

详细条款请查看 [LICENSE](LICENSE) 文件。

如需商业授权或有任何疑问，请联系授权中心。

## 🤝 贡献

欢迎提交 Issue 和 Pull Request。

## 📞 支持

如有问题或建议，请通过以下方式联系：
- 提交 GitHub Issue
- 发送邮件至技术支持

---

**HostBox** - 让服务器管理和建站更简单 📱✨

