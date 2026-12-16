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

  /// 调试便利：iOS 模拟器每次重装都要手填地址和账号。
  /// 用 `--dart-define=HB_SEED_ADDRESS=... --dart-define=HB_SEED_USER=...`
  /// `--dart-define=HB_SEED_PASS=...` 预置一台；release 构建不带这些宏。
  static const _seedAddress = String.fromEnvironment('HB_SEED_ADDRESS');
  static const _seedUser = String.fromEnvironment('HB_SEED_USER');
  static const _seedPass = String.fromEnvironment('HB_SEED_PASS');

  @override
  Future<List<ServerConfig>> build() async {
    final saved = await _store.load();
    if (saved.isNotEmpty ||
        _seedAddress.isEmpty ||
        _seedUser.isEmpty ||
        _seedPass.isEmpty) {
      return saved;
    }
    var name = _seedAddress;
    String token = '';
    DateTime? expiresAt;
    try {
      final session = await HostboxApi.login(_seedAddress, _seedUser, _seedPass);
      token = session.token;
      expiresAt = session.expiresAt;
      name = (await HostboxApi(_seedAddress, token).systemInfo()).name;
    } catch (_) {
      // 连不上就把地址当名字，进页面后用户可以自己改
    }
    final seed = ServerConfig(
      id: ServerConfig.newId(),
      name: name,
      address: _seedAddress,
      token: token,
      username: _seedUser,
      tokenExpiresAt: expiresAt,
    );
    await _store.save([seed]);
    await _store.setActive(seed.id);
    return [seed];
  }

  /// 先拿账号密码登录一次，再读系统信息；连不上就不保存。
  Future<void> add({
    required String name,
    required String address,
    required String username,
    required String password,
    bool activate = false,
  }) async {
    final session = await HostboxApi.login(address, username, password);
    final info = await HostboxApi(address, session.token).systemInfo();
    final server = ServerConfig(
      id: ServerConfig.newId(),
      name: name.trim().isEmpty ? info.name : name.trim(),
      address: address.trim(),
      token: session.token,
      username: session.username,
      tokenExpiresAt: session.expiresAt,
    );
    final list = [...(state.value ?? const <ServerConfig>[]), server];
    await _store.save(list);
    state = AsyncData(list);
    if (activate || ref.read(activeIdProvider).valueOrNull == null) {
      await ref.read(activeIdProvider.notifier).set(server.id);
    }
  }

  /// 改一台已保存的服务器。
  ///
  /// 传了密码就重新登录换新令牌（地址变了、令牌过期都走这条路）；
  /// 密码留空表示只改名字/备注，沿用原来的令牌。
  Future<void> edit(
    String id, {
    required String name,
    required String address,
    String username = '',
    String password = '',
  }) async {
    final current = state.value ?? const <ServerConfig>[];
    final old = current.where((s) => s.id == id).firstOrNull;
    var token = old?.token ?? '';
    var expiresAt = old?.tokenExpiresAt;
    var account = username.trim().isEmpty ? (old?.username ?? '') : username.trim();
    if (password.isNotEmpty) {
      final session = await HostboxApi.login(
        address,
        account.isEmpty ? (old?.username ?? '') : account,
        password,
      );
      token = session.token;
      expiresAt = session.expiresAt;
      account = session.username;
    }
    final info = await HostboxApi(address, token).systemInfo();
    final list = current
        .map(
          (s) => s.id != id
              ? s
              : s.copyWith(
                  name: name.trim().isEmpty ? info.name : name.trim(),
                  address: address.trim(),
                  token: token,
                  username: account,
                  tokenExpiresAt: expiresAt,
                ),
        )
        .toList();
    await _store.save(list);
    state = AsyncData(list);
  }

  /// 令牌快到期就悄悄换一张新的，用户不会在正常使用中被动掉线。
  ///
  /// 到期前两天、或者不知道什么时候到期（老版本面板登录时没返回）才换；
  /// 换失败且是真过期（401）就把令牌清掉，让页面走「重新登录」的引导；
  /// 断网之类的临时问题则保持原样，下次再试。
  DateTime? _lastRenewAt;

  Future<void> renewExpiring() async {
    // 启动时页面重建可能连着调两次，一分钟内只查一次就够了。
    final last = _lastRenewAt;
    if (last != null && DateTime.now().difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _lastRenewAt = DateTime.now();
    // 启动时服务器列表可能还在从钥匙串里读，等它读完再判断，别当成"没有服务器"。
    List<ServerConfig> current;
    try {
      current = await future;
    } catch (_) {
      current = state.value ?? const <ServerConfig>[];
    }
    if (current.isEmpty) return;
    final now = DateTime.now();
    var changed = false;
    final next = <ServerConfig>[];
    for (final s in current) {
      if (s.token.isEmpty) {
        next.add(s);
        continue;
      }
      final due = s.tokenExpiresAt == null ||
          s.tokenExpiresAt!.difference(now) < const Duration(days: 2);
      if (!due) {
        next.add(s);
        continue;
      }
      try {
        final session = await HostboxApi(s.address, s.token).refresh();
        next.add(
          s.copyWith(token: session.token, tokenExpiresAt: session.expiresAt),
        );
        changed = true;
      } on ApiException catch (e) {
        if (e.isAuth) {
          next.add(
            s.copyWith(
              token: '',
              tokenExpiresAt: DateTime.fromMillisecondsSinceEpoch(0),
            ),
          );
          changed = true;
        } else {
          next.add(s);
        }
      } catch (_) {
        next.add(s);
      }
    }
    if (!changed) return;
    await _store.save(next);
    state = AsyncData(next);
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
  return server == null ? null : HostboxApi(server.address, server.token);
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

  /// 静默刷新：保留已有缓存数据（或空态），不触发 AsyncLoading，避免界面闪烁骨架屏。
  Future<void> silentRefresh() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      state = AsyncData(await api.overview());
    } catch (e, st) {
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }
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

  /// 静默刷新：保留已有列表，不切回 AsyncLoading，避免自动刷新时反复闪出骨架屏。
  Future<void> silentRefresh() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      state = AsyncData(await api.projects());
    } catch (e, st) {
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }
}

final projectsProvider =
    AsyncNotifierProvider<ProjectsNotifier, List<ProjectSummary>>(
      ProjectsNotifier.new,
    );

/// 全局心跳：AppShell 每 12 秒 +1，回到前台也 +1。
///
/// 列表页监听它做静默刷新（不清空旧数据、不转圈），首页/项目列表直接
/// 调用 silentRefresh，保证后台更新不闪烁骨架屏。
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

/// 站内通知。收到实时事件或操作变更时静默拉取，不重触发 loading 态。
class NotificationsNotifier extends AsyncNotifier<List<NotificationInfo>> {
  @override
  Future<List<NotificationInfo>> build() async {
    final api = ref.watch(apiProvider);
    if (api == null) return const [];
    return api.notifications();
  }

  Future<void> silentRefresh() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      state = AsyncData(await api.notifications());
    } catch (e, st) {
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, List<NotificationInfo>>(
      NotificationsNotifier.new,
    );

/// 面板新版本检测：优先问当前面板 `/system/update`，旧版未配更新源时回退查官方平台。
final updateInfoProvider = FutureProvider<UpdateInfo?>((ref) async {
  final api = ref.watch(apiProvider);
  if (api == null) return null;
  final overview = ref.watch(overviewProvider).valueOrNull;
  try {
    return await api.checkUpdateWithFallback(server: overview?.server);
  } catch (_) {
    return null;
  }
});

/// 当前会话内用户点掉的新版本提示版本号（避免重复打扰）。
final dismissedUpdateVersionProvider = StateProvider<String?>((ref) => null);

/// 当前服务器是否已配置 AI API Key。
final aiConfiguredProvider = FutureProvider<bool>((ref) async {
  final api = ref.watch(apiProvider);
  if (api == null) return false;
  final res = await api.aiSettings();
  return res.hasKey;
});
