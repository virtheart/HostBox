import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// 账号与成员：改内置管理员的登录密码，给同事开子账号。
///
/// 网页端在「设置」里分两块；手机上合成一页，进门就是密码，往下一屏是成员。
class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  final _old = TextEditingController();
  final _fresh = TextEditingController();
  final _again = TextEditingController();
  bool _savingPwd = false;

  List<MemberInfo> _items = const [];
  String _owner = '';
  bool _loading = true;
  String? _error;

  List<DeviceSession> _devices = const [];
  bool _devicesLoading = true;
  String? _devicesError;
  String? _dropping;

  @override
  void initState() {
    super.initState();
    _load();
    _loadDevices();
  }

  @override
  void dispose() {
    _old.dispose();
    _fresh.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      final r = await api.members();
      if (!mounted) return;
      setState(() {
        _items = r.items;
        _owner = r.owner;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg) => AppToast.show(context, msg);

  /// 「登录设备」跟成员是两件事，各自失败各自重试，不要互相拖累。
  Future<void> _loadDevices() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      final list = await api.sessions();
      if (!mounted) return;
      setState(() {
        _devices = list;
        _devicesError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _devicesError = '$e');
    } finally {
      if (mounted) setState(() => _devicesLoading = false);
    }
  }

  Future<bool> _confirmDrop(String title, String note) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              note,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Button(
                    label: '取消',
                    onTap: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Button(
                    label: '退出登录',
                    accent: true,
                    onTap: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return ok ?? false;
  }

  Future<void> _dropDevice(DeviceSession d) async {
    if (!await _confirmDrop(
      '让「${d.device}」退出登录？',
      '那台设备上的登录会立刻失效，需要重新输入账号密码才能再进来。',
    )) {
      return;
    }
    setState(() => _dropping = d.id);
    try {
      await ref.read(apiProvider)?.revokeSession(d.id);
      if (!mounted) return;
      _toast('已让「${d.device}」退出登录');
      await _loadDevices();
    } catch (e) {
      if (mounted) _toast('$e');
    } finally {
      if (mounted) setState(() => _dropping = null);
    }
  }

  Future<void> _dropOthers() async {
    final others = _devices.where((d) => !d.current).length;
    if (!await _confirmDrop(
      '退出其他 $others 台设备？',
      '只保留当前这台，其他设备都要重新登录。',
    )) {
      return;
    }
    try {
      await ref.read(apiProvider)?.revokeOtherSessions();
      if (!mounted) return;
      _toast('其他设备已全部退出');
      await _loadDevices();
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _savePassword() async {
    final old = _old.text;
    final fresh = _fresh.text;
    if (old.isEmpty) return _toast('先填一下现在的密码');
    if (fresh.length < 8) return _toast('新密码至少 8 位');
    if (fresh != _again.text) return _toast('两次输入的新密码不一致');
    setState(() => _savingPwd = true);
    try {
      await ref.read(apiProvider)!.changePassword(old, fresh);
      if (!mounted) return;
      _old.clear();
      _fresh.clear();
      _again.clear();
      _toast('密码已修改，下次登录用新密码');
    } catch (e) {
      if (mounted) _toast('$e');
    } finally {
      if (mounted) setState(() => _savingPwd = false);
    }
  }

  Future<void> _create() async {
    final res = await showModalBottomSheet<(String, String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _MemberSheet(),
    );
    if (res == null || !mounted) return;
    try {
      await ref
          .read(apiProvider)!
          .createMember(res.$1, res.$2, res.$3);
      if (!mounted) return;
      _toast('已添加账号「${res.$1}」');
      await _load();
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _resetPassword(MemberInfo m) async {
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ResetSheet(username: m.username),
    );
    if (res == null || !mounted) return;
    try {
      await ref.read(apiProvider)!.resetMemberPassword(m.username, res);
      if (!mounted) return;
      _toast('已重置「${m.username}」的密码');
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _delete(MemberInfo m) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.ink.withValues(alpha: 0.42),
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '删除账号「${m.username}」？',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '删除后这个账号无法再登录面板，已经做过的事会留在操作记录里。',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.6,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Text(
                          '取消',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.dangerInk,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Text(
                          '删除账号',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(apiProvider)!.deleteMember(m.username);
      if (!mounted) return;
      _toast('已删除「${m.username}」');
      await _load();
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '账号与成员',
        subtitle: '登录密码、团队子账号',
        onRefresh: _load,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _CardTitle(
                    icon: AppIcons.keyOff,
                    title: '修改登录密码',
                    hint: '改完立刻生效，App 不用重新绑定；网页端下次登录用新密码。',
                  ),
                  _Field(label: '现在的密码', controller: _old, obscure: true),
                  _Field(
                    label: '新密码',
                    controller: _fresh,
                    obscure: true,
                    hint: '至少 8 位',
                  ),
                  _Field(label: '再输一次新密码', controller: _again, obscure: true),
                  const SizedBox(height: 2),
                  _Button(
                    label: _savingPwd ? '保存中…' : '保存新密码',
                    accent: true,
                    busy: _savingPwd,
                    onTap: _savingPwd ? null : _savePassword,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CardTitle(
                    icon: AppIcons.devices,
                    title: '登录设备',
                    hint: _devicesLoading || _devicesError != null
                        ? '账号正登录在哪台设备上。用着的会话会自动续期，闲置 30 天才过期。'
                        : '${_devices.length} 台设备在用，用着的会自动续期，闲置 30 天才过期。',
                  ),
                  if (_devicesLoading)
                    const SkeletonRows(count: 2, height: 44, icon: false)
                  else if (_devicesError != null)
                    StateHint(message: _devicesError!, onRetry: _loadDevices)
                  else ...[
                    for (final d in _devices)
                      _DeviceRow(
                        device: d,
                        busy: _dropping == d.id,
                        onDrop: () => _dropDevice(d),
                      ),
                    if (_devices.where((d) => !d.current).isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _Button(label: '退出其他设备', onTap: _dropOthers),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CardTitle(
                    icon: AppIcons.users,
                    title: '团队成员',
                    hint: _items.isEmpty
                        ? '还没有子账号。给同事开一个，不用共用管理员密码。'
                        : '${_items.length} 个子账号。管理员能部署和改配置，只读账号只能看。',
                  ),
                  if (_loading)
                    const SkeletonRows(count: 2, height: 44, icon: false)
                  else if (_error != null)
                    StateHint(message: _error!, onRetry: _load)
                  else ...[
                    _MemberRow(
                      name: _owner.isEmpty ? 'admin' : _owner,
                      role: 'admin',
                      note: '内置管理员',
                      locked: true,
                    ),
                    for (final m in _items)
                      _MemberRow(
                        name: m.username,
                        role: m.role,
                        note: m.lastLogin == null
                            ? '还没登录过'
                            : '上次登录 ${relativeTime(m.lastLogin!.toIso8601String())}',
                        onReset: () => _resetPassword(m),
                        onDelete: () => _delete(m),
                      ),
                    if (_items.isEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Text(
                          '只有你一个人在用就不用加。加子账号后，对方用账号密码在网页端或 App 里登录，权限按角色区分。',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.6,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _Button(
                      label: '新增成员',
                      icon: AppIcons.add,
                      onTap: _create,
                    ),
                  ],
                ],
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

class _CardTitle extends StatelessWidget {
  const _CardTitle({
    required this.icon,
    required this.title,
    required this.hint,
  });

  final AppIconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: AppIcon(icon, size: 16, color: AppColors.accent),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          hint,
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.6,
            color: AppColors.inkMuted,
          ),
        ),
        const SizedBox(height: 13),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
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
            style: const TextStyle(fontSize: 13, color: AppColors.ink),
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

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.icon,
    this.accent = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final AppIconData? icon;
  final bool accent;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = !enabled
        ? AppColors.inkFaint
        : accent
        ? Colors.white
        : AppColors.ink;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: !enabled
              ? AppColors.canvas
              : accent
              ? AppColors.accent
              : AppColors.canvas,
          borderRadius: BorderRadius.circular(13),
          border: accent ? null : Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              AppIcon(icon!, size: 15, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: busy ? fg.withValues(alpha: 0.75) : fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.role,
    required this.note,
    this.locked = false,
    this.onReset,
    this.onDelete,
  });

  final String name;
  final String role;
  final String note;
  final bool locked;
  final VoidCallback? onReset;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final admin = role == 'admin';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: admin ? AppColors.accentSoft : AppColors.glassSoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              name.characters.first.toUpperCase(),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: admin ? AppColors.accent : AppColors.inkMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: admin ? AppColors.accentSoft : AppColors.glassSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        admin ? '管理员' : '只读',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: admin ? AppColors.accent : AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          if (!locked) ...[
            _MiniAction(label: '重置密码', onTap: onReset),
            const SizedBox(width: 6),
            _MiniAction(label: '删除', danger: true, onTap: onDelete),
          ],
        ],
      ),
    );
  }
}

/// 「登录设备」里的一行：哪台设备、IP、最近什么时候用过。
class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.device,
    required this.busy,
    required this.onDrop,
  });

  final DeviceSession device;
  final bool busy;
  final VoidCallback onDrop;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (device.ip.isNotEmpty) device.ip,
      '最近使用 ${relativeTime(device.lastSeen?.toIso8601String())}',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: device.current ? AppColors.accentSoft : AppColors.glassSoft,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              AppIcons.devices,
              size: 15,
              color: device.current ? AppColors.accent : AppColors.inkMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        device.device,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (device.current) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          '当前设备',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          if (!device.current)
            _MiniAction(
              label: busy ? '退出中…' : '退出',
              danger: true,
              onTap: busy ? null : onDrop,
            ),
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: danger ? AppColors.dangerInk : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

/// 新增成员抽屉：账号、初始密码、角色。
class _MemberSheet extends StatefulWidget {
  const _MemberSheet();

  @override
  State<_MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends State<_MemberSheet> {
  final _name = TextEditingController();
  final _pwd = TextEditingController();
  String _role = 'viewer';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pwd.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9_-]{2,23}$').hasMatch(name)) {
      setState(() => _error = '账号 3-24 位，字母开头，只能用字母、数字、下划线和短横线');
      return;
    }
    if (_pwd.text.length < 8) {
      setState(() => _error = '密码至少 8 位');
      return;
    }
    Navigator.of(context).pop((name, _pwd.text, _role));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '新增成员',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          '对方拿到账号和初始密码后，在网页端登录就能用。',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const AppIcon(
                      AppIcons.close,
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Field(label: '账号', controller: _name, hint: '字母开头，如 zhangsan'),
                  _Field(
                    label: '初始密码',
                    controller: _pwd,
                    obscure: true,
                    hint: '至少 8 位',
                  ),
                  const Text(
                    '角色',
                    style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 6),
                  SegmentedPills<String>(
                    value: _role,
                    options: const [
                      PillOption('viewer', '只读'),
                      PillOption('admin', '管理员'),
                    ],
                    onChanged: (v) => setState(() => _role = v),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _role == 'admin'
                        ? '管理员可以部署、改配置、删除项目。'
                        : '只读账号能看全部数据，所有写操作都会被拒绝。',
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.5,
                      color: AppColors.inkFaint,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.dangerInk,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: _Button(
                      label: '取消',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Button(
                      label: '添加',
                      accent: true,
                      onTap: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 重置密码抽屉。
class _ResetSheet extends StatefulWidget {
  const _ResetSheet({required this.username});

  final String username;

  @override
  State<_ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends State<_ResetSheet> {
  final _pwd = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pwd.dispose();
    super.dispose();
  }

  void _submit() {
    if (_pwd.text.length < 8) {
      setState(() => _error = '新密码至少 8 位');
      return;
    }
    Navigator.of(context).pop(_pwd.text);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Text(
                '重置「${widget.username}」的密码',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '改完告诉对方新密码，让对方登录后自己再改一次。',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _Field(label: '新密码', controller: _pwd, obscure: true),
                  if (_error != null)
                    Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.dangerInk,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: _Button(
                      label: '取消',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Button(
                      label: '保存',
                      accent: true,
                      onTap: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}