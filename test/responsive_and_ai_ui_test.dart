import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/assistant.dart';
import 'package:hostbox/core/models.dart';
import 'package:hostbox/core/providers.dart';
import 'package:hostbox/ui/navigation/app_tab.dart';
import 'package:hostbox/ui/pages/assistant_page.dart';
import 'package:hostbox/ui/pages/home/home_data.dart';
import 'package:hostbox/ui/pages/home/home_widgets.dart';
import 'package:hostbox/ui/pages/home_page.dart';
import 'package:hostbox/ui/pages/projects_page.dart';
import 'package:hostbox/ui/theme/app_assets.dart';
import 'package:hostbox/ui/theme/app_colors.dart';
import 'package:hostbox/ui/theme/app_icons.dart';
import 'package:hostbox/ui/widgets/app_bottom_bar.dart';
import 'package:hostbox/ui/widgets/page_scaffold.dart';
import 'package:hostbox/ui/widgets/segmented_pills.dart';
import 'package:hostbox/ui/widgets/skeletons.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAiChatController extends AiChatController {
  _FakeAiChatController() : super(null);

  @override
  Future<void> loadChats() async {}
}

class _StubOverviewNotifier extends OverviewNotifier {
  _StubOverviewNotifier(this._initial);

  final AsyncValue<Overview> _initial;

  @override
  Future<Overview> build() async => _initial.requireValue;

  void setLoadingWithPrevious(Overview prev) {
    state = const AsyncLoading<Overview>().copyWithPrevious(AsyncData(prev));
  }
}

class _StubProjectsNotifier extends ProjectsNotifier {
  _StubProjectsNotifier(this._initial);

  final List<ProjectSummary> _initial;

  @override
  Future<List<ProjectSummary>> build() async => _initial;

  void setLoadingWithPreviousEmpty() {
    state = const AsyncLoading<List<ProjectSummary>>().copyWithPrevious(
      const AsyncData(<ProjectSummary>[]),
    );
  }
}

class _StubNotificationsNotifier extends NotificationsNotifier {
  @override
  Future<List<NotificationInfo>> build() async => const [];

  void setLoadingWithPreviousEmpty() {
    state = const AsyncLoading<List<NotificationInfo>>().copyWithPrevious(
      const AsyncData(<NotificationInfo>[]),
    );
  }
}

void main() {
  Future<void> setSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('QuickActionsRow renders 4 equal-width items cleanly at 320px and 360px', (
    tester,
  ) async {
    const actions = [
      QuickAction(label: '应用商店', icon: AppAssets.actionDeploy),
      QuickAction(label: '新建项目', icon: AppAssets.actionProject),
      QuickAction(label: '域名管理', icon: AppAssets.actionDomain),
      QuickAction(label: '镜像管理', icon: AppAssets.actionContainer),
    ];

    for (final width in [320.0, 360.0]) {
      await setSize(tester, Size(width, 640));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: QuickActionsRow(actions: actions, onTap: (_) {}),
            ),
          ),
        ),
      );
      await tester.pump();

      for (final a in actions) {
        expect(find.text(a.label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('TabPage header and SegmentedPills do not overflow at 320px', (
    tester,
  ) async {
    await setSize(tester, const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabPage(
            title: '容器与监控管理',
            subtitle: '共 12 个，8 个运行中，狭小屏幕也不挤压标题',
            actions: [
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                onPressed: () {},
                icon: const AppIcon(AppIcons.layers, color: AppColors.ink),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                onPressed: () {},
                icon: const AppIcon(AppIcons.more, color: AppColors.ink),
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedPills<bool>(
                  value: true,
                  options: const [
                    PillOption(true, '全部'),
                    PillOption(false, '运行中'),
                  ],
                  onChanged: (_) {},
                ),
                const SizedBox(height: 12),
                SegmentedPills<String>(
                  value: '1h',
                  options: const [
                    PillOption('1h', '1时'),
                    PillOption('3h', '3时'),
                    PillOption('24h', '24时'),
                    PillOption('7d', '7天'),
                    PillOption('30d', '30天'),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('容器与监控管理'), findsOneWidget);
    expect(find.text('全部'), findsOneWidget);
    expect(find.text('30天'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppBottomBar fits 320px narrow screens without overflow', (
    tester,
  ) async {
    await setSize(tester, const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomBar(
              current: AppTab.containers,
              onSelected: (_) {},
              onAi: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AssistantPage prompts API Key setup when unconfigured', (
    tester,
  ) async {
    await setSize(tester, const Size(360, 780));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiConfiguredProvider.overrideWith((ref) async => false),
          aiChatProvider.overrideWith((ref) => _FakeAiChatController()),
        ],
        child: const MaterialApp(home: AssistantPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('尚未配置 AI API Key'), findsOneWidget);
    expect(find.text('前往配置 API Key'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AssistantPage renders welcome screen and frosted composer when configured',
    (tester) async {
      await setSize(tester, const Size(360, 780));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            aiConfiguredProvider.overrideWith((ref) async => true),
            aiChatProvider.overrideWith((ref) => _FakeAiChatController()),
          ],
          child: const MaterialApp(home: AssistantPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('有什么要处理的？'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage and ProjectsPage do not flash Skeletons when reloading after initial load',
    (tester) async {
      await setSize(tester, const Size(360, 780));
      const fakeOverview = Overview(
        server: ServerInfo(
          name: 'node-1',
          os: 'Debian 12',
          arch: 'amd64',
          cpuCores: 4,
          uptime: 3600,
          docker: '27.0',
          dockerOk: true,
          version: '0.1.5',
          domain: '',
        ),
        counts: OverviewCounts(
          projects: 0,
          containers: 0,
          running: 0,
          domains: 0,
          images: 0,
        ),
        usage: Usage(
          cpu: 0.1,
          mem: 0.2,
          memUsed: 100,
          memTotal: 500,
          disk: 0.3,
          diskUsed: 100,
          diskTotal: 1000,
        ),
        containers: [],
      );

      final ovNotifier = _StubOverviewNotifier(const AsyncData(fakeOverview));
      final prNotifier = _StubProjectsNotifier(const []);
      final ntNotifier = _StubNotificationsNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            overviewProvider.overrideWith(() => ovNotifier),
            projectsProvider.overrideWith(() => prNotifier),
            notificationsProvider.overrideWith(() => ntNotifier),
            updateInfoProvider.overrideWith((ref) async => null),
            connectivityProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: HomePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 首次加载完成后，如果进入刷新 loading（哪怕项目与通知列表为空），也不应闪烁骨架屏。
      ovNotifier.setLoadingWithPrevious(fakeOverview);
      prNotifier.setLoadingWithPreviousEmpty();
      ntNotifier.setLoadingWithPreviousEmpty();
      await tester.pump();

      expect(find.byType(SkeletonClusterCard), findsNothing);
      expect(find.byType(SkeletonRows), findsNothing);
      expect(find.byType(SkeletonShimmer), findsNothing);
      expect(find.text('还没有应用或项目，点这里去应用商店一键部署'), findsOneWidget);

      // 同样验证 ProjectsPage 在空列表刷新时不闪烁 SkeletonProjectCards
      final prNotifier2 = _StubProjectsNotifier(const []);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('projects-scope'),
          overrides: [
            projectsProvider.overrideWith(() => prNotifier2),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ProjectsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      prNotifier2.setLoadingWithPreviousEmpty();
      await tester.pump();

      expect(find.byType(SkeletonProjectCards), findsNothing);
      expect(find.text('还没有项目，点右上角新建一个'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
