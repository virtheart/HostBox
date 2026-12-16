import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_background.dart';
import 'app_bottom_bar.dart';
import 'app_refresh.dart';

/// 四个 Tab 页共用的外壳：统一背景、安全区、大标题和右侧操作。
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
    this.onRefresh,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final List<Widget> actions;

  /// 下拉刷新；为空时内容仍可滚动，但不显示刷新指示。
  final RefreshCallback? onRefresh;

  /// 二级页面：左侧返回按钮，标题缩小到返回键右侧（与 AI 助手页头部一致）。
  final bool showBack;

  Widget _subHeader(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: '返回',
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const AppIcon(AppIcons.back, color: AppColors.ink),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(width: 4),
          ...actions,
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 380;
    final hPad = showBack ? (narrow ? 14.0 : 18.0) : (narrow ? 16.0 : 22.0);
    final contentPadding = EdgeInsets.fromLTRB(
      hPad,
      showBack ? 10 : 18,
      hPad,
      MediaQuery.paddingOf(context).bottom + AppBottomBar.contentBottomInset,
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showBack)
          _subHeader(context)
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: narrow ? 25 : 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: actions,
                ),
              ],
            ],
          ),
        const SizedBox(height: 18),
        child,
      ],
    );

    final content = AppBackground(
      child: SafeArea(
        bottom: false,
        child: onRefresh == null
            ? SingleChildScrollView(padding: contentPadding, child: body)
            : AppRefresh(
                onRefresh: onRefresh!,
                padding: contentPadding,
                child: body,
              ),
      ),
    );

    // 二级页是 push 出来的新路由，外面没有 Scaffold 兜底。缺了它，
    // 文字拿不到 Material 的默认样式，会带上 Flutter 调试用的黄色双下划线。
    if (showBack) {
      return Scaffold(backgroundColor: Colors.transparent, body: content);
    }
    return content;
  }
}

/// 列表加载中、出错、空数据时共用的一块提示。
class StateHint extends StatelessWidget {
  const StateHint({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x8CFFFFFF)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.inkMuted,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ],
      ),
    );
  }
}
