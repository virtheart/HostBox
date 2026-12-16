import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/ui/widgets/app_toast.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AppToast 文字带 Material 祖先且无下划线装饰', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => AppToast.show(context, '测试提示'),
              child: const Text('触发'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('触发'));
    await tester.pump();

    final textFinder = find.text('测试提示');
    expect(textFinder, findsOneWidget);
    expect(
      find.ancestor(of: textFinder, matching: find.byType(Material)),
      findsWidgets,
    );
    final textWidget = tester.widget<Text>(textFinder);
    expect(textWidget.style?.decoration, TextDecoration.none);

    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump();
    expect(find.text('测试提示'), findsNothing);
  });
}
