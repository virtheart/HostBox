import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// 接口出错时带上后端给的中文提示，页面直接显示。
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 面板接口的薄封装：带 API Key，解析 JSON，把错误翻译成中文。
class HostboxApi {
  HostboxApi(String address, this.apiKey) : base = _normalize(address);

  final String base;
  final String apiKey;

  /// 接受 `https://panel.example.com`、`http://1.2.3.4:7170`，也接受不带协议的地址。
  static String _normalize(String address) {
    var a = address.trim();
    if (a.isEmpty) return '';
    if (!a.contains('://')) a = 'https://$a';
    a = a.replaceFirst(RegExp(r'/api/v1.*$'), '');
    return a.replaceFirst(RegExp(r'/+$'), '');
  }

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $apiKey',
        'Accept': 'application/json',
      };

  Future<dynamic> _send(String method, String path, {Object? body}) async {
    final uri = Uri.parse('$base/api/v1$path');
    http.Response res;
    try {
      final request = http.Request(method, uri)
        ..headers.addAll(_headers)
        ..followRedirects = false;
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final streamed = await request.send().timeout(const Duration(seconds: 20));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException('连不上服务器，请检查地址、网络，或者面板是否在运行');
    }
    if (res.statusCode == 401) {
      throw const ApiException('API Key 不对、已经过期，或者被吊销了');
    }
    if (res.statusCode == 403) {
      throw const ApiException('这个 API Key 没有权限做这件事');
    }
    dynamic data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      data = null;
    }
    if (res.statusCode >= 400) {
      final message = data is Map && data['error'] != null ? '${data['error']}' : '请求失败（${res.statusCode}）';
      throw ApiException(message);
    }
    return data;
  }

  Future<ServerInfo> systemInfo() async =>
      ServerInfo.fromJson(Map<String, dynamic>.from(await _send('GET', '/system/info') as Map));

  Future<Overview> overview() async =>
      Overview.fromJson(Map<String, dynamic>.from(await _send('GET', '/overview') as Map));

  Future<List<ProjectSummary>> projects() async {
    final data = await _send('GET', '/projects') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ProjectSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<ProjectDetail> project(int id) async =>
      ProjectDetail.fromJson(Map<String, dynamic>.from(await _send('GET', '/projects/$id') as Map));

  Future<ProjectSummary> createProject(String name, String title) async =>
      ProjectSummary.fromJson(
        Map<String, dynamic>.from(
          await _send('POST', '/projects', body: {'name': name, 'title': title}) as Map,
        ),
      );

  Future<ProjectDetail> saveGraph(int id, Map<String, dynamic> graph) async =>
      ProjectDetail.fromJson(Map<String, dynamic>.from(await _send('PUT', '/projects/$id/graph', body: graph) as Map));

  Future<Job> deploy(int id) async =>
      Job.fromJson(Map<String, dynamic>.from(await _send('POST', '/projects/$id/deploy') as Map));

  Future<Job> stop(int id) async =>
      Job.fromJson(Map<String, dynamic>.from(await _send('POST', '/projects/$id/stop') as Map));

  Future<Job> job(String id) async =>
      Job.fromJson(Map<String, dynamic>.from(await _send('GET', '/jobs/$id') as Map));

  Future<List<String>> logs(int projectId, String service) async {
    final data = await _send('GET', '/projects/$projectId/logs?service=${Uri.encodeQueryComponent(service)}&tail=200') as Map;
    return (data['lines'] as List? ?? const []).map((e) => '$e').toList();
  }

  Future<List<ContainerInfo>> containers({bool all = true}) async {
    final data = await _send('GET', '/containers?all=${all ? '1' : '0'}') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ContainerInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> containerAction(String id, String action) async {
    await _send('POST', '/containers/$id/$action');
  }

  Future<MonitorSeries> monitor({String range = '3h'}) async =>
      MonitorSeries.fromJson(Map<String, dynamic>.from(await _send('GET', '/monitor/series?range=$range') as Map));
}
