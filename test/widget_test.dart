import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/app.dart';
import 'package:hostbox/ui/widgets/app_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('四个 Tab 和 AI 入口都在', (tester) async {
    await tester.pumpWidget(const HostboxApp());
    await tester.pump();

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
        matching: find.byIcon(Icons.auto_awesome_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('首页把概览、应用和动态都渲染出来', (tester) async {
    await tester.pumpWidget(const HostboxApp());
    await tester.pump();

    expect(find.text('我的工作空间'), findsOneWidget);
    expect(find.text('服务器运行正常'), findsOneWidget);
    expect(find.text('我的应用'), findsOneWidget);
    expect(find.text('最近动态'), findsOneWidget);
    expect(find.text('灵构界后台'), findsOneWidget);
  });

  testWidgets('点 AI 会拉起面板', (tester) async {
    await tester.pumpWidget(const HostboxApp());
    await tester.pump();

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.byIcon(Icons.auto_awesome_rounded),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('交给 AI'), findsOneWidget);
  });

  testWidgets('MiSans 和图片资源都打进包里', (tester) async {
    final regular = await rootBundle.load('assets/fonts/MiSans-Regular.ttf');
    expect(regular.lengthInBytes, greaterThan(1000000));

    final bg = await rootBundle.load('assets/images/bg_peach.png');
    expect(bg.lengthInBytes, greaterThan(100000));
  });
}
