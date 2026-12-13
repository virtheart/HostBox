import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'app_background.dart';

/// 四个 Tab 页共用的外壳：统一背景、安全区、大标题和右侧操作。
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
    this.onRefresh,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final List<Widget> actions;

  /// 下拉刷新；为空时内容仍可滚动，但不显示刷新指示。
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, 18, 22, MediaQuery.paddingOf(context).bottom + 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 28,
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
                      style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );

    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: onRefresh == null
            ? content
            : RefreshIndicator(onRefresh: onRefresh!, child: content),
      ),
    );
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
            style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.inkMuted),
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
