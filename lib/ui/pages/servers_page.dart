import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/providers.dart';
import '../../core/server_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_background.dart';
import '../widgets/app_dialogs.dart';
import 'provision_page.dart';

/// 服务器页：第一次启动时在这里添加面板；之后从首页的服务器名称进来切换、编辑或添加。
class ServersPage extends ConsumerStatefulWidget {
  const ServersPage({super.key, this.onDone});

  /// 从弹层里打开时，保存或切换后关闭弹层。
  final VoidCallback? onDone;

  @override
  ConsumerState<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends ConsumerState<ServersPage> {
  /// 添加或编辑都用同一个底部抽屉：地址、账号、密码、名称在一屏里改完。
  Future<void> _openEditor([ServerConfig? server]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ServerSheet(server: server),
    );
    if (saved == true && server == null) widget.onDone?.call();
  }

  /// 远程安装：用当前面板把 HostBox 装到一台全新的服务器上。
  Future<void> _openProvision() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const ProvisionPage()),
    );
    if (done == true) widget.onDone?.call();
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
                                ? '先添加一台装了 HostBox 的服务器'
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
                if (servers.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.glass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0x8CFFFFFF)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '还没有连接任何服务器',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          '• 已有面板：点下方「添加服务器」输入地址和账号登录\n'
                          '• 全新空机器：点「装一台新服务器」，手机直连 SSH 自动装好 HostBox',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.6,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                for (final s in servers) ...[
                  _ServerCard(
                    server: s,
                    active: activeId == s.id,
                    onSwitch: () {
                      ref.read(activeIdProvider.notifier).set(s.id);
                      widget.onDone?.call();
                    },
                    onEdit: () => _openEditor(s),
                    onDelete: () =>
                        ref.read(serversProvider.notifier).remove(s.id),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                _AddServerButton(onTap: () => _openEditor()),
                const SizedBox(height: 10),
                _ProvisionButton(onTap: _openProvision),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddServerButton extends StatelessWidget {
  const _AddServerButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppIcons.add, size: 17, color: AppColors.accent),
            SizedBox(width: 6),
            Text(
              '添加服务器',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 没装过 HostBox 的服务器：从这里让它自己装好。
class _ProvisionButton extends StatelessWidget {
  const _ProvisionButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.glassSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppIcon(AppIcons.rocket, size: 17, color: AppColors.ink),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '装一台新服务器',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '刚买的机器，填 IP 和密码就装好',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkMuted.withValues(alpha: 0.9),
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

class _ServerCard extends StatelessWidget {
  const _ServerCard({
    required this.server,
    required this.active,
    required this.onSwitch,
    required this.onEdit,
    required this.onDelete,
  });

  final ServerConfig server;
  final bool active;
  final VoidCallback onSwitch;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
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
          // 登录过期或换了地址，都从这里改。
          IconButton(
            tooltip: '编辑这台服务器',
            onPressed: onEdit,
            icon: const AppIcon(
              AppIcons.edit,
              size: 19,
              color: AppColors.inkMuted,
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

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showAppConfirmDialog(
      context,
      title: '删除服务器？',
      message: '只从 App 里移除「${server.name}」，不会改动服务器上的任何东西。',
      confirmLabel: '删除',
      icon: AppIcons.delete,
      tone: AppDialogTone.danger,
    );
    if (ok == true) onDelete();
  }
}

/// 添加 / 编辑服务器的底部抽屉。
class _ServerSheet extends ConsumerStatefulWidget {
  const _ServerSheet({this.server});

  /// 为空表示新增；有值表示编辑这台。
  final ServerConfig? server;

  @override
  ConsumerState<_ServerSheet> createState() => _ServerSheetState();
}

class _ServerSheetState extends ConsumerState<_ServerSheet> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _user;
  final _pass = TextEditingController();
  bool _testing = false;
  bool _saving = false;
  bool _obscurePass = true;
  String? _testResult;
  String? _error;

  bool get _isEdit => widget.server != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.server?.name ?? '');
    _address = TextEditingController(text: widget.server?.address ?? '');
    _user = TextEditingController(text: widget.server?.username ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  /// 测试连接 = 真的登录一次，能进来说明账号密码和地址都对。
  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
      _error = null;
    });
    try {
      final session = await HostboxApi.login(
        _address.text,
        _user.text,
        _pass.text,
      );
      final info = await HostboxApi(_address.text, session.token).systemInfo();
      if (!mounted) return;
      setState(
        () => _testResult = '登录成功：${session.username} · ${info.name} · hostbox ${info.version}',
      );
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final store = ref.read(serversProvider.notifier);
      if (_isEdit) {
        await store.edit(
          widget.server!.id,
          name: _name.text,
          address: _address.text,
          username: _user.text,
          password: _pass.text,
        );
      } else {
        await store.add(
          name: _name.text,
          address: _address.text,
          username: _user.text,
          password: _pass.text,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          MediaQuery.paddingOf(context).bottom + 30,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEdit ? '编辑服务器' : '添加服务器',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const AppIcon(AppIcons.close, size: 20),
                ),
              ],
            ),
            Text(
              _isEdit
                  ? '登录过期或换了地址，在这里重新输入密码保存即可，不用重新添加一台。'
                  : '用面板的账号密码登录，和网页端登录是同一个账号。',
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            _Field(
              label: '名称（可不填）',
              hint: '默认用主机名',
              controller: _name,
            ),
            const SizedBox(height: 10),
            _Field(
              label: '面板地址',
              hint: 'https://panel.example.com',
              controller: _address,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 10),
            _Field(
              label: '账号',
              hint: 'admin',
              controller: _user,
            ),
            const SizedBox(height: 10),
            _Field(
              label: _isEdit ? '密码（留空表示不重新登录）' : '密码',
              hint: _isEdit ? '登录过期时重新输入密码' : '面板登录密码',
              controller: _pass,
              obscure: _obscurePass,
              trailing: IconButton(
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
                icon: AppIcon(
                  _obscurePass ? AppIcons.eye : AppIcons.eyeOff,
                  size: 18,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
            if (_testResult != null) ...[
              const SizedBox(height: 12),
              _Note(text: _testResult!, tone: _NoteTone.ok),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              _Note(text: _error!, tone: _NoteTone.bad),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: _testing ? '测试中…' : '测试连接',
                    onTap: _testing || _saving ? null : _test,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetButton(
                    label: _saving
                        ? '登录中…'
                        : (_isEdit ? '保存修改' : '登录并保存'),
                    primary: true,
                    onTap: _testing || _saving ? null : _save,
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

enum _NoteTone { ok, bad }

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.tone});

  final String text;
  final _NoteTone tone;

  @override
  Widget build(BuildContext context) {
    final ok = tone == _NoteTone.ok;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ok ? AppColors.okFill : AppColors.dangerFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          height: 1.5,
          color: ok ? AppColors.okInk : AppColors.dangerInk,
        ),
      ),
    );
  }
}

/// 抽屉里的两颗按钮：等高、等宽、同一个圆角，只用底色区分主次。
class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, this.onTap, this.primary = false});

  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary
              ? (disabled ? AppColors.accentSoft : AppColors.accent)
              : AppColors.canvas,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: primary
                ? (disabled ? AppColors.accent : AppColors.onAccent)
                : AppColors.ink,
          ),
        ),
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
    this.keyboardType,
    this.trailing,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: trailing,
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