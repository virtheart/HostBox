import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/models.dart';
import 'package:hostbox/ui/pages/home/home_data.dart';
import 'package:hostbox/ui/pages/home_page.dart';

void main() {
  group('unified project lifecycle status', () {
    ProjectSummary makeProject({
      int id = 1,
      String name = 'wordpress-916',
      String title = 'WordPress',
      String phase = '',
      String statusText = '',
      String statusReason = '',
      String desiredState = '',
      int running = 0,
      int total = 2,
      Job? job,
      List<ServiceState> services = const [],
    }) => ProjectSummary(
      id: id,
      name: name,
      title: title,
      phase: phase,
      statusText: statusText,
      statusReason: statusReason,
      desiredState: desiredState,
      createdAt: '2026-12-16T14:00:00Z',
      updatedAt: '2026-12-16T14:00:00Z',
      services: services,
      running: running,
      total: total,
      job: job,
    );

    test('deploying project never maps to AppStatus.error or false alarm', () {
      final deploying = makeProject(
        phase: 'deploying',
        statusText: '部署中…',
        running: 0,
        total: 2,
        job: const Job(
          id: 'j_1',
          kind: 'deploy',
          projectId: 1,
          status: 'running',
          lines: [],
          startedAt: '2026-12-16T14:00:00Z',
        ),
      );
      expect(mapProjectPhaseToAppStatus(deploying.effectivePhase), AppStatus.progressing);

      final health = computeClusterHealth(overview: null, projects: [deploying]);
      expect(health.level, AppStatus.progressing);
      expect(health.title, contains('部署中'));
    });

    test('intentionally stopped and draft projects do not trigger warnings', () {
      final stopped = makeProject(
        id: 1,
        phase: 'stopped',
        statusText: '已停止',
        desiredState: 'stopped',
        running: 0,
        total: 2,
      );
      final draft = makeProject(
        id: 2,
        phase: 'draft',
        statusText: '未部署',
        running: 0,
        total: 2,
      );

      expect(mapProjectPhaseToAppStatus(stopped.effectivePhase), AppStatus.stopped);
      expect(mapProjectPhaseToAppStatus(draft.effectivePhase), AppStatus.draft);

      final health = computeClusterHealth(overview: null, projects: [stopped, draft]);
      expect(health.level, AppStatus.running);
      expect(health.title, '服务器运行正常');
    });

    test('failed deploy and crashed service report AppStatus.error with reason', () {
      final failed = makeProject(
        id: 1,
        phase: 'failed',
        statusText: '部署失败',
        statusReason: '服务 db 启动后立即异常退出',
      );
      expect(mapProjectPhaseToAppStatus(failed.effectivePhase), AppStatus.error);

      final health = computeClusterHealth(overview: null, projects: [failed]);
      expect(health.level, AppStatus.error);
      expect(health.title, '有 1 个项目异常');
      expect(health.subtitle, '服务 db 启动后立即异常退出');
    });

    test('degraded project reports AppStatus.warning', () {
      final degraded = makeProject(
        id: 1,
        phase: 'degraded',
        statusText: '1/2 运行中',
        statusReason: '服务 db 当前已停止',
        running: 1,
        total: 2,
      );
      expect(mapProjectPhaseToAppStatus(degraded.effectivePhase), AppStatus.warning);
      final health = computeClusterHealth(overview: null, projects: [degraded]);
      expect(health.level, AppStatus.warning);
    });

    test('client fallback derives stopped instead of error for old backend Exited(0)', () {
      final legacyStopped = makeProject(
        desiredState: 'stopped',
        running: 0,
        total: 1,
        services: const [
          ServiceState(
            name: 'redis',
            type: 'db',
            image: 'redis:8',
            state: 'exited',
            status: 'Exited (0) 1 hour ago',
            statusText: '已停止 1 小时前',
          ),
        ],
      );
      expect(legacyStopped.effectivePhase, 'stopped');
      expect(mapProjectPhaseToAppStatus(legacyStopped.effectivePhase), AppStatus.stopped);
    });
  });
}
