import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';

/// 连接密钥：App、脚本、CI 都用它访问面板。
///
/// 手机上只做「看清楚 + 吊销」—— 新建要复制一串明文，留在网页端更稳妥。
class ApiKeysPage extends ConsumerStatefulWidget {
  const ApiKeysPage({super.key});

  @override
  ConsumerState<ApiKeysPage> createState() => _ApiKeysPageState();
}

class _ApiKeysPageState extends ConsumerState<ApiKeysPage> {
  List<ApiKey> _items = const [];
  bool _loading = true;
  String? _error;
  int? _revoking;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final items = await ref.read(apiProvider)!.apiKeys();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) setState(() => _error = '$e');
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _revoke(ApiKey key) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.ink.withValues(alpha: 0.42),
      builder: (_) => _ConfirmDialog(
        title: '吊销「${key.name}」？',
        message:
            '用这个密钥的 App、脚本和 CI 会立刻失去访问权限，需要回去换新的密钥。'
            '${key.prefix.isEmpty ? '' : '\n\n前缀 ${key.prefix}…'}',
      ),
    );
    if (ok != true) return;
    setState(() => _revoking = key.id);
    try {
      await ref.read(apiProvider)!.revokeApiKey(key.id);
      if (!mounted) return;
      AppToast.show(context, '已吊销「${key.name}」');
      await _load(silent: true);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _revoking = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = _items.where((k) => k.expired).length;
    return TabPage(
      showBack: true,
      title: '连接密钥',
      subtitle: _loading && _items.isEmpty
          ? '正在读取…'
          : '${_items.length} 个${expired > 0 ? ' · $expired 个已过期' : ''}',
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && _items.isEmpty)
            const SkeletonRows(count: 3, height: 74)
          else if (_items.isEmpty)
            const StateHint(message: '还没有连接密钥，去网页端「设置 · 连接密钥」建一个')
          else
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x0D000000)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A2B241B),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _items.length; i++) ...[
                      _KeyRow(
                        key0: _items[i],
                        busy: _revoking == _items[i].id,
                        onRevoke: () => _revoke(_items[i]),
                      ),
                      if (i != _items.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 16,
                          color: Color(0x0F000000),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            '密钥的明文只在创建时显示一次，这里只能看到前缀。新建或换新请在网页端「设置 · 连接密钥」操作。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.6,
              color: AppColors.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.key0,
    required this.busy,
    required this.onRevoke,
  });

  final ApiKey key0;
  final bool busy;
  final VoidCallback onRevoke;

  static String _day(DateTime? t) {
    if (t == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final used = key0.lastUsedAt;
    final expires = key0.expiresAt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        key0.name.isEmpty ? '未命名密钥' : key0.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (key0.expired) ...[
                      const SizedBox(width: 6),
                      const _Pill(
                        text: '已过期',
                        fill: AppColors.dangerFill,
                        ink: AppColors.dangerInk,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${key0.prefix}…',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontFamily: 'monospace',
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    used == null ? '还没用过' : '最后使用 ${_day(used)}',
                    expires == null ? '永久有效' : '${_day(expires)} 到期',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.inkFaint,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: busy ? null : onRevoke,
            borderRadius: BorderRadius.circular(999),
            child: Opacity(
              opacity: busy ? 0.5 : 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dangerFill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  busy ? '吊销中…' : '吊销',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dangerInk,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.fill, required this.ink});

  final String text;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: ink),
      ),
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _DialogButton(
                    label: '取消',
                    danger: false,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DialogButton(
                    label: '确认吊销',
                    danger: true,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.danger,
    required this.onTap,
  });

  final String label;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: danger ? AppColors.dangerInk : AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: danger ? AppColors.onAccent : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
