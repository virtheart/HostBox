import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/ui/theme/app_colors.dart';
import 'package:hostbox/ui/theme/app_icons.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'AppIcon preserves requested size inside tight badge container instead of stretching',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.infoFill,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIcons.info,
                  size: 18,
                  color: AppColors.infoInk,
                ),
              ),
            ),
          ),
        ),
      );

      final containerBox = tester.renderObject<RenderBox>(
        find.byType(Container).first,
      );
      final hugeIconBox = tester.renderObject<RenderBox>(
        find.byType(HugeIcon),
      );
      expect(containerBox.size, const Size(36, 36));
      expect(hugeIconBox.size, const Size(18, 18));
    },
  );
}
