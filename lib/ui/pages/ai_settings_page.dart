import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// AI 助手设置：Key、思考深度、联网搜索。和网页端「设置 · AI 助手」同一套接口。
///
/// Key 只在服务器上保存，回显永远为空；留空保存表示沿用上次的 Key。
class AiSettingsPage extends ConsumerStatefulWidget {
  const AiSettingsPage({super.key});

  @override
  ConsumerState<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends ConsumerState<AiSettingsPage> {
  final _key = TextEditingController();
  final _model = TextEditingController();
  String _thinking = 'low';
  bool _webSearch = true;
  bool _hasKey = false;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String? _error;
  String? _reply;

  static const _thinkingOptions = <PillOption<String>>[
    PillOption('low', '快速'),
    PillOption('high', '深度'),
    PillOption('none', '关闭'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      final r = await api.aiSettings();
      if (!mounted) return;
      setState(() {
        _model.text = r.config.model;
        _thinking = r.config.thinking;
        _webSearch = r.config.webSearch;
        _hasKey = r.hasKey;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  AiConfig _build() => AiConfig(
    apiKey: _key.text.trim(),
    model: _model.text.trim().isEmpty ? 'deepseek-flash' : _model.text.trim(),
    thinking: _thinking,
    webSearch: _webSearch,
  );

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final r = await ref.read(apiProvider)!.saveAiSettings(_build());
      ref.invalidate(aiConfiguredProvider);
      if (!mounted) return;
      setState(() {
        _hasKey = r.hasKey;
        _key.clear();
      });
      AppToast.show(context, 'AI 配置已保存');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _error = null;
      _reply = null;
    });
    try {
      // 测试用的是服务端保存的配置，所以先把当前表单存下去再测。
      await ref.read(apiProvider)!.saveAiSettings(_build());
      ref.invalidate(aiConfiguredProvider);
      if (!mounted) return;
      setState(() {
        _hasKey = true;
        _key.clear();
      });
      final reply = await ref.read(apiProvider)!.testAi();
      if (!mounted) return;
      setState(() => _reply = reply.isEmpty ? '（模型没有返回文字）' : reply);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: 'AI 助手',
        subtitle: '用哪个模型、怎么想、能不能联网',
        actions: [
          GestureDetector(
            onTap: _testing || _saving ? null : _test,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _testing ? '连接中…' : '测试连接',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ),
          ),
        ],
        onRefresh: _load,
        child: _loading
            ? const SkeletonRows(count: 3)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerFill,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: AppColors.dangerInk,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '对话由 DeepSeek 驱动。Key 只存在这台服务器上，保存后不再回显。',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.65,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _Field(
                          label: _hasKey
                              ? 'DeepSeek API Key（已保存）'
                              : 'DeepSeek API Key',
                          controller: _key,
                          obscure: true,
                          mono: true,
                          hint: _hasKey ? '留空沿用上次的 Key' : 'sk-…',
                        ),
                        _Field(
                          label: '模型',
                          controller: _model,
                          mono: true,
                          hint: 'deepseek-flash',
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '思考深度',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 7),
                        SegmentedPills<String>(
                          value: _thinking,
                          options: _thinkingOptions,
                          onChanged: (v) => setState(() => _thinking = v),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          switch (_thinking) {
                            'high' => '复杂排查用：会先推理再回答，等待更久。',
                            'none' => '只回答不推理，最快但容易答错细节。',
                            _ => '日常问答和巡检的默认档位。',
                          },
                          style: const TextStyle(
                            fontSize: 10.5,
                            height: 1.5,
                            color: AppColors.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _Toggle(
                          label: '允许联网搜索',
                          hint: '遇到不熟悉的外部软件问题，先查资料再回答，按搜索次数另计费',
                          value: _webSearch,
                          onChanged: (v) => setState(() => _webSearch = v),
                        ),
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap: _saving ? null : _save,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _saving
                                  ? AppColors.curtain
                                  : AppColors.accent,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              _saving ? '保存中…' : '保存 AI 配置',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _saving
                                    ? AppColors.inkMuted
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_reply != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.okFill,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              AppIcon(
                                AppIcons.checkCircle,
                                size: 13,
                                color: AppColors.okInk,
                              ),
                              SizedBox(width: 5),
                              Text(
                                '连接成功',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.okInk,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '模型回复：$_reply',
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.6,
                              color: AppColors.okInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    '改完 Key 或模型后，App 里的 AI 对话会立刻用新配置，不用重新登录。',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.6,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.mono = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            obscureText: obscure,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.ink,
              fontFamily: mono ? 'monospace' : null,
            ),
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              hintStyle: const TextStyle(
                fontSize: 12,
                color: AppColors.inkFaint,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                style: const TextStyle(
                  fontSize: 10.5,
                  height: 1.45,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.accent,
          inactiveTrackColor: AppColors.curtain,
          inactiveThumbColor: Colors.white,
        ),
      ],
    );
  }
}