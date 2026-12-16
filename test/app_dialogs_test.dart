import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/ui/theme/app_icons.dart';
import 'package:hostbox/ui/widgets/app_dialogs.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'showAppConfirmDialog renders unified HostBox card, codeBlock and returns true/false',
    (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showAppConfirmDialog(
                    ctx,
                    title: '删除项目？',
                    message: '确定删除测试项目吗？',
                    confirmLabel: '删除项目',
                    icon: AppIcons.delete,
                    tone: AppDialogTone.danger,
                    codeBlock: 'echo test-cmd',
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('删除项目？'), findsOneWidget);
      expect(find.text('确定删除测试项目吗？'), findsOneWidget);
      expect(find.text('echo test-cmd'), findsOneWidget);

      await tester.tap(find.text('删除项目'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    },
  );

  testWidgets(
    'showAppInputSheet validates duplicate input inline and returns trimmed result',
    (tester) async {
      String? output;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  output = await showAppInputSheet(
                    ctx,
                    title: '重命名项目',
                    subtitle: '修改显示名称',
                    fieldLabel: '项目名称',
                    hintText: '输入新名称',
                    initialValue: 'OldName',
                    confirmLabel: '保存',
                    validator: (v) =>
                        v.toLowerCase() == 'existing' ? '已有同名项目「$v」' : null,
                  );
                },
                child: const Text('rename'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('重命名项目'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Existing');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('已有同名项目「Existing」'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  FreshSite  ');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(output, 'FreshSite');
    },
  );
}
