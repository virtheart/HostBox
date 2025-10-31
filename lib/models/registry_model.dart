/// 镜像仓库模型
class RegistryModel {
  final String registryId;
  final String registryName;
  final String? imagePrefix;
  final String username;
  final String registryUrl;
  final String registryType;
  final String? organizationId;
  final String? serverId;
  final String? createdAt;

  RegistryModel({
    required this.registryId,
    required this.registryName,
    this.imagePrefix,
    required this.username,
    required this.registryUrl,
    required this.registryType,
    this.organizationId,
    this.serverId,
    this.createdAt,
  });

  factory RegistryModel.fromJson(Map<String, dynamic> json) {
    return RegistryModel(
      registryId: json['registryId'] as String,
      registryName: json['registryName'] as String,
      imagePrefix: json['imagePrefix'] as String?,
      username: json['username'] as String,
      registryUrl: json['registryUrl'] as String,
      registryType: json['registryType'] as String? ?? 'cloud',
      organizationId: json['organizationId'] as String?,
      serverId: json['serverId'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'registryId': registryId,
      'registryName': registryName,
      'imagePrefix': imagePrefix,
      'username': username,
      'registryUrl': registryUrl,
      'registryType': registryType,
      'organizationId': organizationId,
      'serverId': serverId,
      'createdAt': createdAt,
    };
  }
}

