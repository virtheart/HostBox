import 'package:flutter/foundation.dart';

/// 部署模型
/// API: deployment.all
class DeploymentModel {
  final String? deploymentId;
  final String? applicationId;
  final String? title;
  final String? status;
  final String? logPath;
  final DateTime? createdAt;
  final DateTime? finishedAt;

  DeploymentModel({
    this.deploymentId,
    this.applicationId,
    this.title,
    this.status,
    this.logPath,
    this.createdAt,
    this.finishedAt,
  });

  factory DeploymentModel.fromJson(Map<String, dynamic> json) {
    return DeploymentModel(
      deploymentId: json['deploymentId'] as String?,
      applicationId: json['applicationId'] as String?,
      title: json['title'] as String?,
      status: json['status'] as String?,
      logPath: json['logPath'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      finishedAt: json['finishedAt'] != null
          ? DateTime.parse(json['finishedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deploymentId': deploymentId,
      'applicationId': applicationId,
      'title': title,
      'status': status,
      'logPath': logPath,
      'createdAt': createdAt?.toIso8601String(),
      'finishedAt': finishedAt?.toIso8601String(),
    };
  }

  /// 获取状态翻译键
  String get statusTextKey {
    // 调试输出实际的状态值
    if (status != null) {
      debugPrint('🔍 部署状态调试 - 原始值: "$status", 小写值: "${status?.toLowerCase()}"');
    }
    
    switch (status?.toLowerCase()) {
      case 'success':
      case 'done':  // 可能是 'done' 状态
        return 'deployment_success';
      case 'running':
        return 'deployment_running';
      case 'error':
      case 'failed':  // 可能是 'failed' 状态
        return 'deployment_error';
      case 'cancelled':
      case 'canceled':  // 美式拼写
        return 'deployment_cancelled';
      default:
        debugPrint('⚠️ 未知的部署状态: "$status"');
        return 'status_unknown';
    }
  }
  
  /// 获取状态显示文字(废弃，使用 statusTextKey.tr)
  @Deprecated('Use statusTextKey.tr instead')
  String get statusText {
    switch (status?.toLowerCase()) {
      case 'success':
        return '部署成功';
      case 'running':
        return '部署中...';
      case 'error':
        return '部署失败';
      case 'cancelled':
        return '已取消';
      default:
        return status ?? '未知';
    }
  }

  /// 获取相对时间翻译键和参数
  String getRelativeTimeKey() {
    if (createdAt == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(createdAt!);

    if (difference.inSeconds < 60) {
      return 'time_just_now';
    } else if (difference.inMinutes < 60) {
      return 'time_minutes_ago';
    } else if (difference.inHours < 24) {
      return 'time_hours_ago';
    } else if (difference.inDays < 7) {
      return 'time_days_ago';
    } else {
      return 'time_weeks_ago';
    }
  }
  
  int getRelativeTimeCount() {
    if (createdAt == null) return 0;
    
    final now = DateTime.now();
    final difference = now.difference(createdAt!);

    if (difference.inSeconds < 60) {
      return 0;
    } else if (difference.inMinutes < 60) {
      return difference.inMinutes;
    } else if (difference.inHours < 24) {
      return difference.inHours;
    } else if (difference.inDays < 7) {
      return difference.inDays;
    } else {
      return (difference.inDays / 7).floor();
    }
  }
  
  /// 获取相对时间(废弃，使用 getRelativeTimeKey().tr)
  @Deprecated('Use getRelativeTimeKey().trParams instead')
  String get relativeTime {
    if (createdAt == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(createdAt!);

    if (difference.inSeconds < 60) {
      return '刚刚';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}小时前';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}天前';
    } else {
      return '${(difference.inDays / 7).floor()}周前';
    }
  }
}

