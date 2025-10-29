/// 证书模型
class CertificateModel {
  final String certificateId;
  final String name;
  final String? certificateData;
  final String? privateKey;
  final String? certificatePath;
  final bool? autoRenew;
  final String? organizationId;
  final String? serverId;
  
  CertificateModel({
    required this.certificateId,
    required this.name,
    this.certificateData,
    this.privateKey,
    this.certificatePath,
    this.autoRenew,
    this.organizationId,
    this.serverId,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      certificateId: json['certificateId'] as String,
      name: json['name'] as String,
      certificateData: json['certificateData'] as String?,
      privateKey: json['privateKey'] as String?,
      certificatePath: json['certificatePath'] as String?,
      autoRenew: json['autoRenew'] as bool?,
      organizationId: json['organizationId'] as String?,
      serverId: json['serverId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'certificateId': certificateId,
      'name': name,
      'certificateData': certificateData,
      'privateKey': privateKey,
      'certificatePath': certificatePath,
      'autoRenew': autoRenew,
      'organizationId': organizationId,
      'serverId': serverId,
    };
  }
}

