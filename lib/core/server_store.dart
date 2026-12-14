import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 一台已配置的面板服务器。
///
/// 登录用的是账号密码，这里只存登录后拿到的会话令牌（7 天有效）和账号名，
/// 密码本身不落盘。令牌过期时在「编辑服务器」里重新输入密码即可。
class ServerConfig {
  const ServerConfig({
    required this.id,
    required this.name,
    required this.address,
    required this.token,
    this.username = '',
    this.tokenExpiresAt,
  });

  final String id;
  final String name;
  final String address;
  final String token;
  final String username;

  /// 令牌到期时间；用来判断什么时候该悄悄续一张新的。
  final DateTime? tokenExpiresAt;

  ServerConfig copyWith({
    String? name,
    String? address,
    String? token,
    String? username,
    DateTime? tokenExpiresAt,
  }) => ServerConfig(
    id: id,
    name: name ?? this.name,
    address: address ?? this.address,
    token: token ?? this.token,
    username: username ?? this.username,
    tokenExpiresAt: tokenExpiresAt ?? this.tokenExpiresAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'token': token,
    'username': username,
    if (tokenExpiresAt != null) 'tokenExpiresAt': tokenExpiresAt!.millisecondsSinceEpoch ~/ 1000,
  };

  factory ServerConfig.fromJson(Map<String, dynamic> j) => ServerConfig(
    id: '${j['id']}',
    name: '${j['name']}',
    address: '${j['address']}',
    token: '${j['token'] ?? ''}',
    username: '${j['username'] ?? ''}',
    tokenExpiresAt: switch (j['tokenExpiresAt']) {
      final num secs when secs > 0 => DateTime.fromMillisecondsSinceEpoch(
        secs.toInt() * 1000,
      ),
      final String secs when (int.tryParse(secs) ?? 0) > 0 =>
        DateTime.fromMillisecondsSinceEpoch(int.parse(secs) * 1000),
      _ => null,
    },
  );

  static String newId() =>
      DateTime.now().microsecondsSinceEpoch.toRadixString(36);
}

/// 服务器列表和当前选中的服务器，整体存进系统钥匙串。
class ServerStore {
  static const _serversKey = 'hostbox.servers.v1';
  static const _activeKey = 'hostbox.active.v1';

  final FlutterSecureStorage _storage;

  ServerStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  Future<List<ServerConfig>> load() async {
    final raw = await _storage.read(key: _serversKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => ServerConfig.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<ServerConfig> servers) async {
    await _storage.write(
      key: _serversKey,
      value: jsonEncode(servers.map((e) => e.toJson()).toList()),
    );
  }

  Future<String?> activeId() => _storage.read(key: _activeKey);

  Future<void> setActive(String? id) async {
    if (id == null || id.isEmpty) {
      await _storage.delete(key: _activeKey);
    } else {
      await _storage.write(key: _activeKey, value: id);
    }
  }
}
