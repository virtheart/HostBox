# 服务详情页面 API 架构说明

## 📋 概述

服务详情页面采用**按需加载**的策略，每个 Tab 在首次切换时加载对应的数据，并缓存结果以避免重复请求。

## 🏗️ 架构设计

### 1. API 服务层 (`lib/services/service_detail_api.dart`)

封装所有服务详情页面相关的 API 调用，提供统一的接口管理。

#### 主要接口分类：

| 类别 | 接口 | 说明 |
|-----|------|------|
| **Docker** | `docker.getContainersByAppNameMatch` | 获取容器信息 |
| **Domain** | `domain.byApplicationId`<br>`domain.byComposeId` | 获取域名列表 |
| **Deployment** | `deployment.all`<br>`deployment.allByCompose` | 获取部署历史 |
| **Preview** | `previewDeployment.all` | 获取预览部署（仅应用） |
| **Schedule** | `schedule.list` | 获取计划任务 |
| **Volume Backup** | `volumeBackups.list` | 获取卷备份 |
| **Git Providers** | `github.githubProviders`<br>`gitlab.gitlabProviders`<br>`bitbucket.bitbucketProviders`<br>`gitea.giteaProviders` | 获取 Git 提供商信息 |
| **Settings & User** | `settings.isCloud`<br>`user.get`<br>`user.haveRootAccess`<br>`settings.getDokployVersion`<br>`project.all`<br>`organization.all`<br>`user.getInvitations` | 系统设置和用户信息 |

### 2. 控制器层 (`lib/views/services/service_detail_controller.dart`)

#### 核心功能：

1. **数据缓存机制**
   ```dart
   // Tab 数据加载状态
   final tabLoadingStates = <int, bool>{}.obs;
   final tabDataCache = <int, Map<String, dynamic>>{}.obs;
   ```

2. **按需加载**
   ```dart
   /// Tab 切换时加载数据
   Future<void> onTabChanged(int index) async {
     currentTabIndex.value = index;
     
     // 如果已经加载过，直接返回
     if (tabDataCache.containsKey(index)) {
       return;
     }
     
     // 根据 Tab 索引和服务类型加载对应数据
     await loadTabData(index);
   }
   ```

3. **数据加载方法映射**
   ```dart
   switch (tabName) {
     case 'General':
       // 使用已加载的 serviceData + 容器信息
       await loadContainerInfo();
       break;
     case 'Domains':
       data = await loadDomains();
       break;
     case 'Deployments':
       data = await loadDeployments();
       break;
     // ... 其他 Tab
   }
   ```

## 📊 Tab 数据加载策略

### 应用类型 (Application)

| Tab | 数据源 | 加载时机 | 缓存 |
|-----|-------|---------|------|
| General | `application.one` + `docker.getContainersByAppNameMatch` + `github.githubProviders` + `gitlab.gitlabProviders` + `bitbucket.bitbucketProviders` + `gitea.giteaProviders` | 页面初始化 + 首次访问 | ✅ |
| Environment | `application.one` 中的 `env` 字段 | 页面初始化 | ✅ |
| Domains | `domain.byApplicationId` | 首次访问 | ✅ |
| Deployments | `deployment.all` | 首次访问 | ✅ |
| Preview Deployments | `previewDeployment.all` | 首次访问 | ✅ |
| Schedules | `schedule.list` (type: application) | 首次访问 | ✅ |
| Volume Backups | `volumeBackups.list` (type: application) | 首次访问 | ✅ |
| Logs | WebSocket 实时 | 访问时 | ❌ |
| Monitoring | 实时数据 | 访问时 | ❌ |
| Advanced | `application.one` | 页面初始化 | ✅ |

### Compose 类型

| Tab | 数据源 | 加载时机 | 缓存 |
|-----|-------|---------|------|
| General | `compose.one` | 页面初始化 | ✅ |
| Environment | `compose.one` 中的 `env` 字段 | 页面初始化 | ✅ |
| Domains | `domain.byComposeId` | 首次访问 | ✅ |
| Deployments | `deployment.allByCompose` | 首次访问 | ✅ |
| Logs | WebSocket 实时 | 访问时 | ❌ |
| Monitoring | 实时数据 | 访问时 | ❌ |
| Advanced | `compose.one` | 页面初始化 | ✅ |

### 数据库类型 (MySQL, PostgreSQL, Redis, MongoDB, MariaDB)

| Tab | 数据源 | 加载时机 | 缓存 |
|-----|-------|---------|------|
| General | `[database].one` (如 `redis.one`) | 页面初始化 | ✅ |
| Environment | `[database].one` 中的 `env` 字段 | 页面初始化 | ✅ |
| Logs | WebSocket 实时 | 访问时 | ❌ |
| Monitoring | 实时数据 | 访问时 | ❌ |
| Advanced | `[database].one` | 页面初始化 | ✅ |

## 🔄 数据流转

```
用户打开服务详情页
    ↓
加载服务基础信息 (application.one / mysql.one / etc.)
    ↓
显示 General Tab (默认)
    ↓
用户切换到其他 Tab
    ↓
检查缓存 (tabDataCache)
    ↓
如果有缓存 → 直接显示
    ↓
如果无缓存 → 调用对应 API → 更新缓存 → 显示
```

## 💾 缓存策略

1. **初始加载**：页面打开时只加载服务基础信息
2. **按需加载**：Tab 首次访问时加载对应数据
3. **缓存复用**：已加载的 Tab 数据被缓存，切换回来时直接使用
4. **实时数据**：Logs 和 Monitoring 不使用缓存，每次访问都实时获取

## 🚀 使用示例

```dart
// 在 main.dart 中初始化 ServiceDetailApi
final apiClient = Get.put(ApiClient());
Get.put(ApplicationService(apiClient));
Get.put(DatabaseService(apiClient));

// 导航到服务详情页
Get.toNamed('/service-detail', arguments: {
  'serviceId': 'z7rbOQhnnWEBYQDi_3Kcc',
  'serviceType': 'application', // application, mysql, postgres, redis, mongo, mariadb, compose
});

// 控制器会自动：
// 1. 加载服务基础信息
// 2. 初始化 General Tab
// 3. 用户切换 Tab 时按需加载数据
```

## 📝 注意事项

1. **错误处理**：所有 API 调用都有 try-catch 包裹，失败时返回空数组或默认值
2. **加载状态**：使用 `tabLoadingStates` 跟踪每个 Tab 的加载状态
3. **性能优化**：避免重复请求，充分利用缓存机制
4. **刷新机制**：用户下拉刷新时清空缓存，重新加载数据

## 🔧 扩展指南

### 添加新的 Tab

1. 在 `tabs` getter 中添加新 Tab 名称
2. 在 `loadTabData` 的 switch 语句中添加对应的 case
3. 如果需要新的 API，在 `ServiceDetailApi` 中添加方法
4. 在 `ServiceDetailPage` 的 `_buildTabContent` 中添加 UI

### 添加新的服务类型

1. 在 `DatabaseService` 或 `ApplicationService` 中添加对应的 `.one` 接口
2. 在 `loadServiceDetail` 的 switch 中添加新类型
3. 在 `tabs` getter 中定义该类型的 Tab 列表

## 📚 相关文件

- `lib/services/service_detail_api.dart` - API 服务层
- `lib/views/services/service_detail_controller.dart` - 控制器层
- `lib/views/services/service_detail_page.dart` - UI 层
- `lib/services/application_service.dart` - 应用服务
- `lib/services/database_service.dart` - 数据库服务

