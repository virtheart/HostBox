import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/app.dart';
import 'package:hostbox/core/models.dart';
import 'package:hostbox/core/providers.dart';
import 'package:hostbox/core/realtime.dart';
import 'package:hostbox/core/server_store.dart';
import 'package:hostbox/ui/theme/app_icons.dart';
import 'package:hostbox/ui/widgets/app_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';

class _StubServers extends Servers {
  @override
  Future<List<ServerConfig>> build() async => const [
    ServerConfig(
      id: 's1',
      name: '灵构界后台',
      address: 'http://127.0.0.1:9',
      token: 'test-token',
      username: 'admin',
    ),
  ];

  @override
  Future<void> renewExpiring() async {}
}

class _StubActiveId extends ActiveId {
  @override
  Future<String?> build() async => 's1';
}

class _StubOverview extends OverviewNotifier {
  @override
  Future<Overview> build() async => const Overview(
    server: ServerInfo(
      name: 'node-1',
      os: 'Debian 12',
      arch: 'amd64',
      cpuCores: 4,
      uptime: 3600,
      docker: '27.0',
      dockerOk: true,
      version: '0.1.10',
      domain: '',
    ),
    counts: OverviewCounts(
      projects: 1,
      containers: 1,
      running: 1,
      domains: 1,
      images: 2,
    ),
    usage: Usage(
      cpu: 0.12,
      mem: 0.3,
      memUsed: 300,
      memTotal: 1000,
      disk: 0.4,
      diskUsed: 400,
      diskTotal: 1000,
    ),
    containers: [],
  );
}

class _StubProjects extends ProjectsNotifier {
  @override
  Future<List<ProjectSummary>> build() async => const [
    ProjectSummary(
      id: 1,
      name: 'linggoujie',
      title: '灵构界后台',
      phase: 'running',
      statusText: '运行中',
      createdAt: '2026-12-16T14:00:00Z',
      updatedAt: '2026-12-16T14:00:00Z',
      services: [
        ServiceState(
          name: 'web',
          type: 'app',
          image: 'nginx:alpine',
          state: 'running',
          status: 'Up 2 hours',
          statusText: '已运行 2 小时',
        ),
      ],
      running: 1,
      total: 1,
    ),
  ];
}

class _StubNotifications extends NotificationsNotifier {
  @override
  Future<List<NotificationInfo>> build() async => const [];
}

List<Override> _stubOverrides() => [
  serversProvider.overrideWith(_StubServers.new),
  activeIdProvider.overrideWith(_StubActiveId.new),
  overviewProvider.overrideWith(_StubOverview.new),
  projectsProvider.overrideWith(_StubProjects.new),
  notificationsProvider.overrideWith(_StubNotifications.new),
  realtimeProvider.overrideWith((ref) => const Stream<RealtimeEvent>.empty()),
  connectivityProvider.overrideWith((ref) => Stream.value(true)),
  updateInfoProvider.overrideWith((ref) async => null),
  aiConfiguredProvider.overrideWith((ref) async => false),
];

void main() {
  testWidgets('四个 Tab 和 AI 入口都在', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _stubOverrides(),
        child: const HostboxApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 首页正文里也有"项目"和小星标，这里只认底栏里的。
    final bar = find.byType(AppBottomBar);
    for (final label in ['首页', '项目', '容器', '监控']) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: bar,
        matching: find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.aiChat,
        ),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('首页把概览、应用和动态都渲染出来', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _stubOverrides(),
        child: const HostboxApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('灵构界后台'), findsWidgets);
    expect(find.text('服务器运行正常'), findsOneWidget);
    expect(find.text('我的应用'), findsOneWidget);
    expect(find.text('最近动态'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('点 AI 未配置时拉起配置引导', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _stubOverrides(),
        child: const HostboxApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.aiChat,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('尚未配置 AI API Key'), findsOneWidget);
    expect(find.text('前往配置'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('底栏占用高度与滚动底部留白保持一致', () {
    expect(AppBottomBar.occupiedHeight, AppBottomBar.trackHeight + 8);
    expect(
      AppBottomBar.contentBottomInset,
      AppBottomBar.occupiedHeight + 16,
    );
    // 96 的旧常量会比底栏多出 34 逻辑像素空白，导致每页底部都空一截。
    expect(AppBottomBar.contentBottomInset, lessThan(96));
  });

  testWidgets('MiSans 和图片资源都打进包里', (tester) async {
    final regular = await rootBundle.load('assets/fonts/MiSans-Regular.ttf');
    expect(regular.lengthInBytes, greaterThan(1000000));

    final bg = await rootBundle.load('assets/images/bg_peach.png');
    expect(bg.lengthInBytes, greaterThan(100000));
  });
}