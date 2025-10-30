import 'package:flutter/foundation.dart';
import '../models/server_model.dart';
import '../models/certificate_model.dart';
import 'api_client.dart';
import 'project_service.dart';

/// 服务器服务
/// API 文档: https://docs.dokploy.com/docs/api
class ServerService {
  final ApiClient _apiClient = ApiClient();
  final ProjectService _projectService = ProjectService();

  /// 获取服务器实时监控数据
  /// 通过汇总所有运行中应用的监控数据来显示服务器状态
  Future<ServerStatsModel?> getServerStats() async {
    try {
      // 1. 获取所有应用
      final applications = await _projectService.getAllApplications();
      if (applications.isEmpty) {
        return null;
      }

      // 2. 获取每个应用的监控数据并汇总
      double totalCpu = 0;
      double totalMemoryUsed = 0;
      double totalMemoryTotal = 0;
      double? diskUsage;
      int validCpuCount = 0;
      int validMemoryCount = 0;

      for (var app in applications) {
        try {
          // 使用 appName 获取监控数据
          final monitoringData = await getAppMonitoring(app.appName);
          if (monitoringData != null) {
            // 提取 CPU
            final cpu = _extractCpuValue(monitoringData);
            if (cpu != null) {
              totalCpu += cpu;
              validCpuCount++;
            }

            // 提取内存（累加实际使用量）
            final memoryData = _extractMemoryData(monitoringData);
            if (memoryData != null) {
              totalMemoryUsed += memoryData['used']!;
              totalMemoryTotal = memoryData['total']!; // 所有容器共享同一总内存
              validMemoryCount++;
            }

            // 磁盘使用率（所有容器共享，只取第一个有效值）
            if (diskUsage == null) {
              final disk = _extractDiskValue(monitoringData);
              if (disk != null) {
                diskUsage = disk;
              }
            }
          }
        } catch (e) {
          // 某个应用获取失败不影响其他应用
          continue;
        }
      }

      // 3. 计算结果
      final avgCpu = validCpuCount > 0 ? totalCpu / validCpuCount : null;
      final memoryPercentage = (validMemoryCount > 0 && totalMemoryTotal > 0) 
          ? (totalMemoryUsed / totalMemoryTotal) * 100 
          : null;

      return ServerStatsModel(
        cpuUsage: avgCpu,
        memoryUsage: memoryPercentage,
        diskUsage: diskUsage,
      );
    } catch (e) {
      debugPrint('获取服务器监控失败: $e');
      return null;
    }
  }

  /// 提取 CPU 使用率
  /// CPU 数据格式: [{"value": "5.01%", "time": "..."}]
  double? _extractCpuValue(Map<String, dynamic> data) {
    try {
      if (!data.containsKey('cpu')) return null;
      
      var cpuData = data['cpu'];
      if (cpuData is List && cpuData.isNotEmpty) {
        final lastPoint = cpuData.last;
        if (lastPoint is Map && lastPoint.containsKey('value')) {
          String valueStr = lastPoint['value'].toString();
          // 去掉百分号并转换为数字
          valueStr = valueStr.replaceAll('%', '').trim();
          return double.tryParse(valueStr);
        }
      }
      return null;
    } catch (e) {
      debugPrint('❌ 解析 CPU 指标失败: $e');
      return null;
    }
  }

  /// 提取内存原始数据（字节数）
  /// 返回 Map 包含 'used' 和 'total' 字段（单位：字节）
  Map<String, double>? _extractMemoryData(Map<String, dynamic> data) {
    try {
      if (!data.containsKey('memory')) return null;
      
      var memoryData = data['memory'];
      if (memoryData is List && memoryData.isNotEmpty) {
        final lastPoint = memoryData.last;
        if (lastPoint is Map && lastPoint.containsKey('value')) {
          final value = lastPoint['value'];
          if (value is Map) {
            // 解析 used 和 total
            final usedStr = value['used']?.toString() ?? '';
            final totalStr = value['total']?.toString() ?? '';
            
            // 转换为字节数
            final used = _parseMemorySize(usedStr);
            final total = _parseMemorySize(totalStr);
            
            if (used != null && total != null) {
              return {'used': used, 'total': total};
            }
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('❌ 解析 Memory 数据失败: $e');
      return null;
    }
  }

  /// 提取磁盘使用率
  /// Disk 数据格式: [{"value": {"diskUsedPercentage": 23.7, ...}, "time": "..."}]
  double? _extractDiskValue(Map<String, dynamic> data) {
    try {
      if (!data.containsKey('disk')) return null;
      
      var diskData = data['disk'];
      if (diskData is List && diskData.isNotEmpty) {
        final lastPoint = diskData.last;
        if (lastPoint is Map && lastPoint.containsKey('value')) {
          final value = lastPoint['value'];
          if (value is Map && value.containsKey('diskUsedPercentage')) {
            final percentage = value['diskUsedPercentage'];
            if (percentage is num) {
              return percentage.toDouble();
            }
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('❌ 解析 Disk 指标失败: $e');
      return null;
    }
  }

  /// 解析内存大小字符串为字节数
  /// 支持格式: "519MiB", "7.761GiB", "1.5TiB" 等
  double? _parseMemorySize(String sizeStr) {
    try {
      if (sizeStr.isEmpty) return null;
      
      // 提取数字部分和单位
      final regex = RegExp(r'([\d.]+)\s*([KMGT]i?B?)');
      final match = regex.firstMatch(sizeStr);
      
      if (match == null) return null;
      
      final numStr = match.group(1);
      final unit = match.group(2)?.toUpperCase() ?? '';
      
      final num = double.tryParse(numStr ?? '');
      if (num == null) return null;
      
      // 转换为字节 (使用二进制: 1KiB = 1024 bytes)
      if (unit.contains('T')) return num * 1024 * 1024 * 1024 * 1024;
      if (unit.contains('G')) return num * 1024 * 1024 * 1024;
      if (unit.contains('M')) return num * 1024 * 1024;
      if (unit.contains('K')) return num * 1024;
      
      return num; // 默认按字节
    } catch (e) {
      debugPrint('❌ 解析内存大小失败: $sizeStr, $e');
      return null;
    }
  }

  /// 获取容器指标
  /// API: user.getContainerMetrics
  Future<Map<String, dynamic>?> getContainerMetrics() async {
    try {
      final response = await _apiClient.get('/user.getContainerMetrics');
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('获取容器指标失败: $e');
      return null;
    }
  }

  /// 获取应用监控数据
  /// API: application.readAppMonitoring
  /// 注意：需要传入 appName 而不是 applicationId
  Future<Map<String, dynamic>?> getAppMonitoring(String appName) async {
    try {
      final response = await _apiClient.get(
        '/application.readAppMonitoring',
        params: {'appName': appName},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('获取应用监控失败: $e');
      return null;
    }
  }

  /// 获取监控令牌
  /// API: user.getMetricsToken
  Future<String?> getMetricsToken() async {
    try {
      final response = await _apiClient.get('/user.getMetricsToken');
      
      if (response.statusCode == 200 && response.data != null) {
        // 返回的可能是 {"token": "xxx"} 或直接是 token 字符串
        if (response.data is Map) {
          return response.data['token'] as String?;
        }
        return response.data as String?;
      }
      return null;
    } catch (e) {
      debugPrint('获取监控令牌失败: $e');
      return null;
    }
  }

  /// 获取 Docker 容器列表
  /// API: docker.getContainers
  Future<List<DockerContainerModel>> getDockerContainers() async {
    try {
      final response = await _apiClient.get('/docker.getContainers');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => DockerContainerModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('获取容器列表失败: $e');
      return [];
    }
  }

  /// 获取所有证书
  /// API: certificates.all (注意是复数)
  Future<List<CertificateModel>> getAllCertificates() async {
    try {
      final response = await _apiClient.get('/certificates.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => CertificateModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('获取证书列表失败: $e');
      return [];
    }
  }
}

