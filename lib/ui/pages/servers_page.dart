import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/providers.dart';
import '../../core/server_store.dart';
import '../theme/app_colors.dart';
import '../widgets/app_background.dart';
import '../theme/app_icons.dart';

/// 服务器页：第一次启动时在这里添加面板；之后从首页的服务器名称进来切换或添加。
class ServersPage extends ConsumerStatefulWidget {
  const ServersPage({super.key, this.onDone});

  /// 从弹层里打开时，保存或切换后关闭弹层。
  final VoidCallback? onDone;

  @override
  ConsumerState<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends ConsumerState<ServersPage> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _key = TextEditingController();
  bool _showForm = false;
  bool _testing = false;
  bool _saving = false;
  String? _testResult;
  String? _error;

  @override
  void initState() {
    super.initState();
    _showForm = ref.read(serversProvider).valueOrNull?.isEmpty ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
      _error = null;
    });
    try {
      final info = await HostboxApi(_address.text, _key.text).systemInfo();
      setState(
        () => _testResult = '连接成功：${info.name} · hostbox ${info.version}',
      );
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(serversProvider.notifier)
          .add(name: _name.text, address: _address.text, apiKey: _key.text);
      _name.clear();
      _address.clear();
      _key.clear();
      setState(() {
        _showForm = false;
        _testResult = null;
      });
      widget.onDone?.call();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('服务器已添加，现在显示的是它的数据')));
      }
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final servers =
        ref.watch(serversProvider).valueOrNull ?? const <ServerConfig>[];
    final activeId = ref.watch(activeIdProvider).valueOrNull;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              18,
              22,
              MediaQuery.paddingOf(context).bottom + 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '服务器',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            servers.isEmpty
                                ? '先添加一台装了 Hostbox 的服务器'
                                : '点一台切换过去，数据会一起刷新',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.onDone != null)
                      IconButton(
                        onPressed: widget.onDone,
                        icon: const AppIcon(
                          AppIcons.close,
                          color: AppColors.ink,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                for (final s in servers) ...[
                  _ServerCard(
                    server: s,
                    active: activeId == s.id,
                    onSwitch: () {
                      ref.read(activeIdProvider.notifier).set(s.id);
                      widget.onDone?.call();
                    },
                    onDelete: () =>
                        ref.read(serversProvider.notifier).remove(s.id),
                  ),
                  const SizedBox(height: 10),
                ],
                if (servers.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _showForm = !_showForm),
                      icon: const AppIcon(AppIcons.add, size: 18),
                      label: const Text('添加服务器'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_showForm || servers.isEmpty) ...[
                  _ServerForm(
                    name: _name,
                    address: _address,
                    apiKey: _key,
                    testing: _testing,
                    saving: _saving,
                    testResult: _testResult,
                    error: _error,
                    onTest: _test,
                    onSave: _save,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServerCard extends StatelessWidget {
  const _ServerCard({
    required this.server,
    required this.active,
    required this.onSwitch,
    required this.onDelete,
  });

  final ServerConfig server;
  final bool active;
  final VoidCallback onSwitch;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active ? AppColors.accent : const Color(0x8CFFFFFF),
          width: active ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: active ? AppColors.accentSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppIcon(
              AppIcons.server,
              size: 20,
              color: active ? AppColors.accent : AppColors.inkMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSwitch,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          server.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (active) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.okFill,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '当前',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.okInk,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    server.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '删除这台服务器',
            onPressed: () => _confirmDelete(context),
            icon: const AppIcon(
              AppIcons.delete,
              size: 19,
              color: AppColors.inkFaint,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除服务器'),
        content: Text('只从 App 里移除「${server.name}」，不会改动服务器上的任何东西。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDelete();
            },
            child: const Text(
              '删除',
              style: TextStyle(color: AppColors.dangerInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServerForm extends StatelessWidget {
  const _ServerForm({
    required this.name,
    required this.address,
    required this.apiKey,
    required this.testing,
    required this.saving,
    required this.testResult,
    required this.error,
    required this.onTest,
    required this.onSave,
  });

  final TextEditingController name;
  final TextEditingController address;
  final TextEditingController apiKey;
  final bool testing;
  final bool saving;
  final String? testResult;
  final String? error;
  final VoidCallback onTest;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x8CFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '添加服务器',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '在 Web 控制台的「设置 → API Key」里创建一个 Key，填到这里。',
            style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 14),
          _Field(label: '名称（可不填）', hint: '默认用主机名', controller: name),
          const SizedBox(height: 10),
          _Field(
            label: '面板地址',
            hint: 'https://panel.example.com 或 http://IP:7170',
            controller: address,
          ),
          const SizedBox(height: 10),
          _Field(
            label: 'API Key',
            hint: 'hb_…',
            controller: apiKey,
            obscure: true,
          ),
          if (testResult != null) ...[
            const SizedBox(height: 10),
            Text(
              testResult!,
              style: const TextStyle(fontSize: 12, color: AppColors.okInk),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(
              error!,
              style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: testing || saving ? null : onTest,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(testing ? '测试中…' : '测试连接'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: testing || saving ? null : onSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(saving ? '保存中…' : '保存并使用'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.obscure = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.accent),
        ),
      ),
    );
  }
}
