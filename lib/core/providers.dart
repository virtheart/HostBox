import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'models.dart';
import 'server_store.dart';

/// 钥匙串只读一次，整个应用共用。
final serverStoreProvider = Provider<ServerStore>((ref) => ServerStore());

/// 服务器列表：加载、添加、删除都在这里，列表变化会自动写回钥匙串。
class Servers extends AsyncNotifier<List<ServerConfig>> {
  ServerStore get _store => ref.read(serverStoreProvider);

  /// 调试便利：iOS 模拟器每次重装都要手填地址和 Key。
  /// 用 `--dart-define=HB_SEED_ADDRESS=... --dart-define=HB_SEED_KEY=...`
  /// 预置一台；release 构建不带这两个宏，就完全不会有影响。
  static const _seedAddress = String.fromEnvironment('HB_SEED_ADDRESS');
  static const _seedKey = String.fromEnvironment('HB_SEED_KEY');

  @override
  Future<List<ServerConfig>> build() async {
    final saved = await _store.load();
    if (saved.isNotEmpty || _seedAddress.isEmpty || _seedKey.isEmpty) {
      return saved;
    }
    var name = _seedAddress;
    try {
      name = (await HostboxApi(_seedAddress, _seedKey).systemInfo()).name;
    } catch (_) {
      // 连不上就把地址当名字，进页面后用户可以自己改
    }
    final seed = ServerConfig(
      id: ServerConfig.newId(),
      name: name,
      address: _seedAddress,
      apiKey: _seedKey,
    );
    await _store.save([seed]);
    await _store.setActive(seed.id);
    return [seed];
  }

  /// 先用填写的地址和 Key 读一次系统信息，连不上就不保存。
  Future<void> add({
    required String name,
    required String address,
    required String apiKey,
  }) async {
    final info = await HostboxApi(address, apiKey).systemInfo();
    final server = ServerConfig(
      id: ServerConfig.newId(),
      name: name.trim().isEmpty ? info.name : name.trim(),
      address: address.trim(),
      apiKey: apiKey.trim(),
    );
    final list = [...(state.value ?? const <ServerConfig>[]), server];
    await _store.save(list);
    state = AsyncData(list);
    if (ref.read(activeIdProvider).valueOrNull == null) {
      await ref.read(activeIdProvider.notifier).set(server.id);
    }
  }

  /// 改一台已保存的服务器：地址、名称或 API Key 换了都走这里。
  /// 先用新配置读一次系统信息，连不上就不落盘，避免把能用的配置改坏。
  Future<void> edit(
    String id, {
    required String name,
    required String address,
    required String apiKey,
  }) async {
    final info = await HostboxApi(address, apiKey).systemInfo();
    final current = state.value ?? const <ServerConfig>[];
    final list = current
        .map(
          (s) => s.id != id
              ? s
              : s.copyWith(
                  name: name.trim().isEmpty ? info.name : name.trim(),
                  address: address.trim(),
                  apiKey: apiKey.trim(),
                ),
        )
        .toList();
    await _store.save(list);
    state = AsyncData(list);
  }

  Future<void> remove(String id) async {
    final current = state.value ?? const <ServerConfig>[];
    final list = current.where((s) => s.id != id).toList();
    await _store.save(list);
    state = AsyncData(list);
    if (ref.read(activeIdProvider).valueOrNull == id) {
      await ref
          .read(activeIdProvider.notifier)
          .set(list.isEmpty ? null : list.first.id);
    }
  }
}

final serversProvider = AsyncNotifierProvider<Servers, List<ServerConfig>>(
  Servers.new,
);

/// 当前选中的服务器。启动时读上次的选择；列表变化后如果它不在了就退回第一台。
class ActiveId extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final store = ref.read(serverStoreProvider);
    final saved = await store.activeId();
    final servers = await ref.watch(serversProvider.future);
    if (saved != null && servers.any((s) => s.id == saved)) return saved;
    final fallback = servers.isEmpty ? null : servers.first.id;
    if (fallback != saved) await store.setActive(fallback);
    return fallback;
  }

  Future<void> set(String? id) async {
    state = AsyncData(id);
    await ref.read(serverStoreProvider).setActive(id);
  }
}

final activeIdProvider = AsyncNotifierProvider<ActiveId, String?>(ActiveId.new);

/// 当前服务器的完整配置；切换服务器后，依赖它的 API 和页面数据会一起重建。
final activeServerProvider = Provider<ServerConfig?>((ref) {
  final servers =
      ref.watch(serversProvider).valueOrNull ?? const <ServerConfig>[];
  final id = ref.watch(activeIdProvider).valueOrNull;
  for (final s in servers) {
    if (s.id == id) return s;
  }
  return null;
});

/// 每个服务器一个 HostboxApi 实例，baseUrl 和 Key 都绑定在这台服务器上。
final apiProvider = Provider<HostboxApi?>((ref) {
  final server = ref.watch(activeServerProvider);
  return server == null ? null : HostboxApi(server.address, server.apiKey);
});

/// 首页数据。面板通过 WebSocket 推最新数据时直接写入，不再重新请求。
class OverviewNotifier extends AsyncNotifier<Overview> {
  @override
  Future<Overview> build() async {
    final api = ref.watch(apiProvider);
    if (api == null) throw const ApiException('还没有添加服务器');
    return api.overview();
  }

  void push(Overview value) => state = AsyncData(value);
}

final overviewProvider = AsyncNotifierProvider<OverviewNotifier, Overview>(
  OverviewNotifier.new,
);

/// 项目列表，同样支持 WebSocket 推送。
class ProjectsNotifier extends AsyncNotifier<List<ProjectSummary>> {
  @override
  Future<List<ProjectSummary>> build() async {
    final api = ref.watch(apiProvider);
    if (api == null) throw const ApiException('还没有添加服务器');
    return api.projects();
  }

  void push(List<ProjectSummary> value) => state = AsyncData(value);
}

final projectsProvider =
    AsyncNotifierProvider<ProjectsNotifier, List<ProjectSummary>>(
      ProjectsNotifier.new,
    );

/// 全局心跳：AppShell 每 12 秒 +1，回到前台也 +1。
///
/// 列表页监听它做静默刷新（不清空旧数据、不转圈），首页/项目列表直接
/// 刷新各自的 FutureProvider。后端目前没有 WebSocket，先用轮询保证数据是新的。
final heartbeatProvider = StateProvider<int>((ref) => 0);

/// 手机当前有没有网络（Wi-Fi / 流量 / 以太网都算有）。
///
/// 启动时先查一次，之后一直听系统广播。断网时首页显示"手机没有网络"，
/// 恢复后 AppShell 会自动重新拉数据，不需要用户手动重试。
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final results = await Connectivity().checkConnectivity();
  yield results.any((r) => r != ConnectivityResult.none);
  yield* Connectivity().onConnectivityChanged.map(
    (results) => results.any((r) => r != ConnectivityResult.none),
  );
});

/// 站内通知。收到实时事件或手动刷新时重新拉取。
final notificationsProvider = FutureProvider<List<NotificationInfo>>((
  ref,
) async {
  final api = ref.watch(apiProvider);
  if (api == null) return const [];
  return api.notifications();
});
