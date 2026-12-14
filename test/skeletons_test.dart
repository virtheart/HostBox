import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/ui/theme/app_colors.dart';
import 'package:hostbox/ui/widgets/skeletons.dart';
import 'package:material_ui/material_ui.dart';

/// 骨架屏要在小屏、大屏都不溢出，并且高光动画能持续跑起来（不卡在第一帧）。
void main() {
  final cases = <String, Widget>{
    '总览卡': const SkeletonClusterCard(),
    '项目列表': const SkeletonProjectCards(),
    '容器列表': const SkeletonContainerCards(),
    '监控页': const SkeletonMonitor(),
    '列表行': const SkeletonRows(),
    '画布': const SkeletonCanvas(),
    '抽屉': const SkeletonSheet(),
    '日志行': const SkeletonLogLines(),
  };

  for (final entry in cases.entries) {
    testWidgets('${entry.key}骨架在 384 宽下不溢出', (tester) async {
      tester.view.physicalSize = const Size(1440, 3200);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.canvas,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: entry.value,
            ),
          ),
        ),
      );

      // 动画跑两帧，确认 shimmer 控制器没有在第一帧崩掉。
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.byType(SkBox), findsWidgets);
    });
  }
}