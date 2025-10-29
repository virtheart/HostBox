/// 证书模型
class CertificateModel {
  final String certificateId;
  final String name;
  final String? certificateType;
  final String? autoRenew;
  final String? createdAt;
  
  CertificateModel({
    required this.certificateId,
    required this.name,
    this.certificateType,
    this.autoRenew,
    this.createdAt,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      certificateId: json['certificateId'] as String,
      name: json['name'] as String,
      certificateType: json['certificateType'] as String?,
      autoRenew: json['autoRenew'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'certificateId': certificateId,
      'name': name,
      'certificateType': certificateType,
      'autoRenew': autoRenew,
      'createdAt': createdAt,
    };
  }
}

