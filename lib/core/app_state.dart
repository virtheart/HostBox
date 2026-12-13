import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';
import 'server_store.dart';

/// 全应用共享的一份状态：有哪些服务器、当前用哪一台、概览数据。
///
/// 页面用 [ListenableBuilder] 监听它，切换服务器后各页重新拉自己的数据。
class HostboxState extends ChangeNotifier {
  HostboxState._();

  static final HostboxState instance = HostboxState._();

  final ServerStore _store = ServerStore();

  List<ServerConfig> servers = [];
  String? activeId;
  bool ready = false;

  Overview? overview;
  bool loadingOverview = false;
  String? overviewError;

  List<ProjectSummary> projects = [];
  bool loadingProjects = false;
  String? projectsError;

  ServerConfig? get active {
    for (final s in servers) {
      if (s.id == activeId) return s;
    }
    return null;
  }

  HostboxApi? get api {
    final a = active;
    return a == null ? null : HostboxApi(a.address, a.apiKey);
  }

  Future<void> boot() async {
    servers = await _store.load();
    activeId = await _store.activeId();
    if (active == null && servers.isNotEmpty) {
      activeId = servers.first.id;
      await _store.setActive(activeId);
    }
    ready = true;
    notifyListeners();
    if (active != null) await refreshAll();
  }

  Future<void> refreshOverview() async {
    final api = this.api;
    if (api == null) return;
    loadingOverview = true;
    overviewError = null;
    notifyListeners();
    try {
      overview = await api.overview();
    } catch (e) {
      overviewError = '$e';
    } finally {
      loadingOverview = false;
      notifyListeners();
    }
  }

  Future<void> refreshProjects() async {
    final api = this.api;
    if (api == null) return;
    loadingProjects = true;
    projectsError = null;
    notifyListeners();
    try {
      projects = await api.projects();
    } catch (e) {
      projectsError = '$e';
    } finally {
      loadingProjects = false;
      notifyListeners();
    }
  }

  /// 首页、项目页切换服务器后一起刷新。
  Future<void> refreshAll() => Future.wait([refreshOverview(), refreshProjects()]);

  /// 测试连接：用填写的地址和 Key 读一次系统信息，成功返回主机名。
  Future<ServerInfo> testConnection(String address, String apiKey) {
    return HostboxApi(address, apiKey).systemInfo();
  }

  Future<void> addServer({
    required String name,
    required String address,
    required String apiKey,
  }) async {
    final info = await testConnection(address, apiKey);
    final server = ServerConfig(
      id: ServerConfig.newId(),
      name: name.trim().isEmpty ? info.name : name.trim(),
      address: address.trim(),
      apiKey: apiKey.trim(),
    );
    servers = [...servers, server];
    await _store.save(servers);
    if (activeId == null) {
      activeId = server.id;
      await _store.setActive(activeId);
      await refreshAll();
    }
    notifyListeners();
  }

  Future<void> selectServer(String id) async {
    if (activeId == id) return;
    activeId = id;
    overview = null;
    overviewError = null;
    await _store.setActive(id);
    notifyListeners();
    await refreshAll();
  }

  Future<void> removeServer(String id) async {
    servers = servers.where((s) => s.id != id).toList();
    await _store.save(servers);
    if (activeId == id) {
      activeId = servers.isNotEmpty ? servers.first.id : null;
      await _store.setActive(activeId);
      overview = null;
      overviewError = null;
      if (activeId != null) await refreshAll();
    }
    notifyListeners();
  }
}
