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

  /// 获取状态显示文字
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

  /// 获取相对时间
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

