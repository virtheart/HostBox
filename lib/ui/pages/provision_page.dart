import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/ssh_provisioner.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';

/// 手机直连 SSH 安装：不需要已有面板，填 IP、SSH 密码、要建的管理员账号，
/// 点开始就能把 HostBox 装到空机器上。
class ProvisionPage extends ConsumerStatefulWidget {
  const ProvisionPage({super.key});

  @override
  ConsumerState<ProvisionPage> createState() => _ProvisionPageState();
}

class _ProvisionPageState extends ConsumerState<ProvisionPage> {
  final _name = TextEditingController();
  final _host = TextEditingController();
  final _sshPort = TextEditingController(text: '22');
  final _sshUser = TextEditingController(text: 'root');
  final _sshPass = TextEditingController();
  final _panelPort = TextEditingController(text: '7170');
  final _adminUser = TextEditingController(text: 'admin');
  final _adminPass = TextEditingController();
  final _domain = TextEditingController();
  final _email = TextEditingController();

  // 调试便利：模拟器没法点按输入，用 --dart-define 预填并自动开始（release 不带）。
  static const _dbgHost = String.fromEnvironment('HB_PROVISION_HOST');
  static const _dbgSshPass = String.fromEnvironment('HB_PROVISION_SSH_PASS');
  static const _dbgPanelPort = String.fromEnvironment('HB_PROVISION_PANEL_PORT');
  static const _dbgAdminPass = String.fromEnvironment('HB_PROVISION_ADMIN_PASS');
  static const _dbgService = String.fromEnvironment('HB_PROVISION_SERVICE');
  static const _dbgAuto = String.fromEnvironment('HB_PROVISION_AUTO');

  String _mirror = 'auto';
  bool _obscureSsh = true;
  bool _obscureAdmin = true;
  bool _starting = false;
  String? _error;

  ProvisionJob? _job;
  SshProvisioner? _provisioner;
  bool _logOpen = false;
  bool _adding = false;
  String? _addError;

  @override
  void initState() {
    super.initState();
    if (_dbgHost.isNotEmpty) {
      _host.text = _dbgHost;
      _sshPass.text = _dbgSshPass;
      _adminPass.text = _dbgAdminPass;
      if (_dbgPanelPort.isNotEmpty) _panelPort.text = _dbgPanelPort;
      if (_dbgService.isNotEmpty) _name.text = '';
    }
    if (_dbgAuto == 'true' && _dbgHost.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  @override
  void dispose() {
    _provisioner?.cancel();
    _name.dispose();
    _host.dispose();
    _sshPort.dispose();
    _sshUser.dispose();
    _sshPass.dispose();
    _panelPort.dispose();
    _adminUser.dispose();
    _adminPass.dispose();
    _domain.dispose();
    _email.dispose();
    super.dispose();
  }

  bool _validEmail(String v) {
    final s = v.trim();
    if (s.isEmpty || s.contains(RegExp(r'\s'))) return false;
    final parts = s.split('@');
    if (parts.length != 2 || parts[0].isEmpty) return false;
    final domain = parts[1];
    return domain.contains('.') && !domain.startsWith('.') && !domain.endsWith('.');
  }

  /// 必填项都齐了才让点「开始安装」，避免空着提交再报错。
  bool get _canStart {
    if (_host.text.trim().isEmpty) return false;
    if (_sshPass.text.isEmpty) return false;
    if (_adminUser.text.trim().isEmpty) return false;
    if (_adminPass.text.length < 8) return false;
    if (_domain.text.trim().isNotEmpty && !_validEmail(_email.text)) {
      return false;
    }
    final sshPort = int.tryParse(_sshPort.text.trim());
    if (sshPort == null || sshPort < 1 || sshPort > 65535) return false;
    final panelPort = int.tryParse(_panelPort.text.trim());
    if (panelPort == null || panelPort < 1 || panelPort > 65535) return false;
    return true;
  }

  int _port(TextEditingController c, int fallback) {
    final v = int.tryParse(c.text.trim());
    if (v == null || v < 1 || v > 65535) return fallback;
    return v;
  }

  Future<void> _start() async {
    if (_host.text.trim().isEmpty) {
      setState(() => _error = '请填服务器 IP 或域名');
      return;
    }
    if (_sshPass.text.isEmpty) {
      setState(() => _error = '请填 SSH 密码');
      return;
    }
    if (_adminPass.text.length < 8) {
      setState(() => _error = '管理员密码至少 8 位');
      return;
    }
    if (_domain.text.trim().isNotEmpty) {
      if (_email.text.trim().isEmpty) {
        setState(() => _error = '配置面板域名时必须填写证书邮箱（用于 Let\'s Encrypt 证书到期告警）');
        return;
      }
      if (!_validEmail(_email.text)) {
        setState(() => _error = '证书邮箱格式不对');
        return;
      }
    }
    _provisioner?.cancel();
    final provisioner = SshProvisioner();
    _provisioner = provisioner;
    setState(() {
      _starting = true;
      _error = null;
      _addError = null;
    });
    try {
      await provisioner.start(
        SshProvisionRequest(
          host: _host.text.trim(),
          sshPort: _port(_sshPort, 22),
          sshUser: _sshUser.text.trim().isEmpty ? 'root' : _sshUser.text.trim(),
          sshPassword: _sshPass.text,
          panelPort: _port(_panelPort, 7170),
          adminUser: _adminUser.text.trim().isEmpty
              ? 'admin'
              : _adminUser.text.trim(),
          adminPassword: _adminPass.text,
          mirrorMode: _mirror,
          serviceName: _dbgService,
          domain: _domain.text.trim(),
          email: _email.text.trim(),
        ),
        onUpdate: (job) {
          if (mounted) setState(() => _job = job);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _cancel() async {
    final job = _job;
    if (job == null) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '停止安装？',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '会断开和这台服务器的连接，已经装到一半的内容可能留在服务器上。',
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.dangerFill,
                foregroundColor: AppColors.dangerInk,
                elevation: 0,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('停止安装'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('继续安装'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    _provisioner?.cancel();
    _provisioner = null;
    if (!mounted) return;
    setState(() => _job = null);
    AppToast.show(context, '已停止安装');
  }

  Future<void> _recheck() async {
    final provisioner = _provisioner;
    if (_job == null || provisioner == null) return;
    try {
      await provisioner.recheck();
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    }
  }

  /// 装完直接把这台服务器存进 App 并切过去，不用再手输一遍地址和密码。
  Future<void> _addAndLogin() async {
    final job = _job;
    if (job == null) return;
    final address = job.baseUrl.isNotEmpty
        ? job.baseUrl
        : 'http://${job.host}:${job.panelPort}';
    setState(() {
      _adding = true;
      _addError = null;
    });
    try {
      await ref
          .read(serversProvider.notifier)
          .add(
            name: _name.text.trim().isEmpty ? job.host : _name.text.trim(),
            address: address,
            username: job.adminUser,
            password: _adminPass.text,
            activate: true,
          );
      if (!mounted) return;
      AppToast.show(context, '已添加并切换到新服务器');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _addError = '$e');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    return TabPage(
      showBack: true,
      title: '装一台新服务器',
      subtitle: job == null
          ? '手机就能装，不用电脑'
          : job.isFailed
          ? '安装中断 · ${job.host}'
          : job.isDone
          ? '已装好 · ${job.host}'
          : '正在安装 · ${job.host}',
      actions: [
        if (job == null)
          IconButton(
            tooltip: '首台服务器怎么装',
            onPressed: _showFirstServerHelp,
            icon: const AppIcon(AppIcons.info, color: AppColors.inkMuted),
          ),
      ],
      child: job == null ? _form() : _progress(job),
    );
  }

  // ── 表单 ──────────────────────────────────────────────────────────────
  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Card(
          title: '服务器',
          note: '就是你刚买的那台机器：云厂商后台能看到 IP 和 root 密码。',
          children: [
            _Field(
              label: 'IP 或域名',
              hint: '1.2.3.4',
              controller: _host,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _Field(
                    label: 'SSH 端口',
                    hint: '22',
                    controller: _sshPort,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 4,
                  child: _Field(
                    label: 'SSH 账号',
                    hint: 'root',
                    controller: _sshUser,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Field(
              label: 'SSH 密码',
              hint: '云厂商给的 root 密码',
              controller: _sshPass,
              onChanged: (_) => setState(() {}),
              obscure: _obscureSsh,
              trailing: IconButton(
                onPressed: () => setState(() => _obscureSsh = !_obscureSsh),
                icon: AppIcon(
                  _obscureSsh ? AppIcons.eye : AppIcons.eyeOff,
                  size: 18,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Card(
          title: '装好后的面板',
          note: '这套账号只在 App 里用一次，装完会自动登录并保存。',
          children: [
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: _Field(
                    label: '管理员账号',
                    hint: 'admin',
                    controller: _adminUser,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: _Field(
                    label: '面板端口',
                    hint: '7170',
                    controller: _panelPort,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Field(
              label: '管理员密码',
              hint: '至少 8 位',
              controller: _adminPass,
              onChanged: (_) => setState(() {}),
              obscure: _obscureAdmin,
              trailing: IconButton(
                onPressed: () => setState(() => _obscureAdmin = !_obscureAdmin),
                icon: AppIcon(
                  _obscureAdmin ? AppIcons.eye : AppIcons.eyeOff,
                  size: 18,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
            const SizedBox(height: 10),
            _Field(
              label: '面板域名（可选）',
              hint: 'panel.example.com，填了自动配 HTTPS',
              controller: _domain,
              required: false,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {}),
            ),
            if (_domain.text.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              _Field(
                label: '证书邮箱',
                hint: '用于 Let\'s Encrypt 证书到期告警',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 6),
              const Text(
                '域名要先解析到这台服务器的 IP，80 / 443 端口要能访问，证书大约 1 分钟签好。',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
            const SizedBox(height: 10),
            _Field(
              label: '备注名（可不填）',
              hint: '例如「香港 2 号机」',
              controller: _name,
              required: false,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _MirrorPicker(
          value: _mirror,
          onChanged: (v) => setState(() => _mirror = v),
        ),
        const SizedBox(height: 12),
        _Note(
          text:
              '会依次做：SSH 直连服务器 → 检查环境 → 下载脚本与程序 → 安装 Docker（已装就跳过）'
              ' → 初始化配置 → 安装并启动服务 → 验证面板。空机器可直接安装，装 Docker 可能需要几分钟。',
          tone: _NoteTone.info,
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          _Note(text: _error!, tone: _NoteTone.bad),
        ],
        const SizedBox(height: 16),
        _PrimaryButton(
          label: _starting ? '正在连接…' : '开始安装',
          busy: _starting,
          onTap: _starting || !_canStart ? null : _start,
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            '带 * 的是必填；管理员密码至少 8 位',
            style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _showFirstServerHelp,
            child: const Text('想用命令行手动装？查看安装命令'),
          ),
        ),
      ],
    );
  }

  // ── 进度 ──────────────────────────────────────────────────────────────
  Widget _progress(ProvisionJob job) {
    final running = job.isRunning;
    final failed = job.isFailed;
    final done = job.isDone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: done
                  ? (job.reachable ? AppColors.okFill : AppColors.warnFill)
                  : const Color(0x8CFFFFFF),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: done
                      ? (job.reachable
                            ? AppColors.okFill
                            : AppColors.warnFill)
                      : AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppIcon(
                  done
                      ? (job.reachable ? AppIcons.check : AppIcons.info)
                      : AppIcons.rocket,
                  size: 20,
                  color: done
                      ? (job.reachable ? AppColors.okInk : AppColors.warnInk)
                      : AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      done
                          ? (job.reachable ? '安装完成' : '装好了，端口还没通')
                          : failed
                          ? '安装中断'
                          : '正在安装…',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      job.baseUrl.isEmpty
                          ? '${job.host} · 面板端口 ${job.panelPort}'
                          : job.baseUrl,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    if (job.mirror.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Docker 源：${job.mirror == 'cn' ? '国内镜像加速' : '官方源'}'
                        '${job.region.isEmpty ? '' : ' · ${job.region == 'CN' ? '国内' : job.region == 'GLOBAL' ? '海外' : job.region}'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x8CFFFFFF)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < job.steps.length; i++)
                _StepRow(step: job.steps[i], last: i == job.steps.length - 1),
            ],
          ),
        ),
        if (job.message.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Note(
            text: job.message,
            tone: job.reachable ? _NoteTone.info : _NoteTone.warn,
          ),
        ],
        if (_addError != null) ...[
          const SizedBox(height: 10),
          _Note(text: _addError!, tone: _NoteTone.bad),
        ],
        const SizedBox(height: 10),
        _LogPanel(
          open: _logOpen,
          log: job.log,
          onToggle: () => setState(() => _logOpen = !_logOpen),
        ),
        const SizedBox(height: 16),
        if (running)
          _PrimaryButton(label: '停止安装', tone: _ButtonTone.ghost, onTap: _cancel)
        else if (failed)
          Column(
            children: [
              _PrimaryButton(label: '重试', onTap: _start),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _job = null),
                  child: const Text('回去改参数'),
                ),
              ),
            ],
          )
        else if (done)
          Column(
            children: [
              _PrimaryButton(
                label: _adding ? '正在登录…' : '添加并登录这台服务器',
                busy: _adding,
                onTap: _adding ? null : _addAndLogin,
              ),
              if (!job.reachable) ...[
                const SizedBox(height: 8),
                _PrimaryButton(
                  label: '重新检测',
                  tone: _ButtonTone.ghost,
                  onTap: _recheck,
                ),
              ],
            ],
          ),
      ],
    );
  }

  /// 也支持在云厂商网页终端里直接贴命令安装。
  Future<void> _showFirstServerHelp() {
    const cmd = 'curl -fsSL https://hostbox.virtheart.com/install.sh | bash';
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.paddingOf(ctx).bottom + 26,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '命令行手动安装',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '除了直接在本页用 SSH 安装，也可以在服务器终端里手动装：\n'
              '1. 在云厂商 App 里打开这台服务器的「网页终端 / VNC」\n'
              '2. 粘贴下面这条命令回车\n'
              '3. 看到「安装完成」后，回到这里用「添加服务器」填地址和账号',
              style: TextStyle(
                fontSize: 12,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: SelectableText(
                cmd,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  fontFamily: 'Menlo',
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.onAccent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(text: cmd));
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) AppToast.show(context, '命令已复制');
                    },
                    child: const Text('复制命令'),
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

// ── 小部件 ──────────────────────────────────────────────────────────────

enum _ButtonTone { primary, ghost }

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onTap,
    this.busy = false,
    this.tone = _ButtonTone.primary,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final _ButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final primary = tone == _ButtonTone.primary;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: primary ? AppColors.accent : AppColors.accentSoft,
          foregroundColor: primary ? AppColors.onAccent : AppColors.accent,
          disabledBackgroundColor: AppColors.gaugeTrack,
          disabledForegroundColor: AppColors.inkFaint,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onTap,
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, this.note, required this.children});

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x8CFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(
              note!,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...children,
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
    this.keyboardType,
    this.trailing,
    this.required = true,
    this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;

  /// 必填项在标题后面加红星；选填的不要吓人。
  final bool required;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
            children: [
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.dangerInk),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.inkFaint),
            filled: true,
            fillColor: AppColors.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            suffixIcon: trailing,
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
              borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _MirrorPicker extends StatelessWidget {
  const _MirrorPicker({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _options = <({String key, String label})>[
    (key: 'auto', label: '自动'),
    (key: 'cn', label: '国内加速'),
    (key: 'global', label: '官方源'),
  ];

  String get _hint => switch (value) {
    'cn' => '强制用国内源，并写入镜像加速。',
    'global' => '强制用 Docker 官方源，不配置加速。',
    _ => '安装时按服务器所在地区自动选择，国内走加速，海外走官方源。',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x8CFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Docker 源',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '默认自动',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EDE6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (final o in _options)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(o.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: value == o.key
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: value == o.key
                              ? const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          o.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: value == o.key
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: value == o.key
                                ? AppColors.ink
                                : AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _hint,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});

  final ProvisionStep step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (step) {
      ProvisionStep(isDone: true) => (AppIcons.checkCircle, AppColors.okInk),
      ProvisionStep(isFailed: true) => (AppIcons.info, AppColors.dangerInk),
      ProvisionStep(isWarn: true) => (AppIcons.info, AppColors.warnInk),
      ProvisionStep(isRunning: true) => (AppIcons.rocket, AppColors.accent),
      _ => (AppIcons.clock, AppColors.inkFaint),
    };
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 4, top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: AppIcon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: step.isRunning
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: step.status == 'pending'
                        ? AppColors.inkFaint
                        : AppColors.ink,
                  ),
                ),
                if (step.detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    step.detail,
                    style: TextStyle(
                      fontSize: 10.8,
                      height: 1.4,
                      color: step.isFailed
                          ? AppColors.dangerInk
                          : AppColors.inkMuted,
                    ),
                  ),
                ],
                if (step.isRunning) ...[
                  const SizedBox(height: 7),
                  const _FlowBar(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 正在进行的那一行下面的流光条：不用转圈，也能看出还在动。
class _FlowBar extends StatefulWidget {
  const _FlowBar();

  @override
  State<_FlowBar> createState() => _FlowBarState();
}

class _FlowBarState extends State<_FlowBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final x = -1.6 + 3.2 * _c.value;
        return Container(
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment(x - 0.8, 0),
              end: Alignment(x + 0.8, 0),
              colors: const [
                Color(0x1AF4550F),
                AppColors.accent,
                Color(0x1AF4550F),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({
    required this.open,
    required this.log,
    required this.onToggle,
  });

  final bool open;
  final String log;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final lines = log.isEmpty ? '还没有输出' : log;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              child: Row(
                children: [
                  const AppIcon(
                    AppIcons.list,
                    size: 16,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      open ? '收起安装日志' : '查看安装日志',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                  AppIcon(
                    open ? AppIcons.expandLess : AppIcons.expandMore,
                    size: 18,
                    color: AppColors.inkFaint,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Container(
              height: 220,
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                reverse: true,
                child: SelectableText(
                  lines,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    fontFamily: 'Menlo',
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _NoteTone { info, ok, warn, bad }

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.tone});

  final String text;
  final _NoteTone tone;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, icon) = switch (tone) {
      _NoteTone.ok => (AppColors.okFill, AppColors.okInk, AppIcons.checkCircle),
      _NoteTone.warn => (AppColors.warnFill, AppColors.warnInk, AppIcons.info),
      _NoteTone.bad => (
        AppColors.dangerFill,
        AppColors.dangerInk,
        AppIcons.info,
      ),
      _NoteTone.info => (AppColors.infoFill, AppColors.infoInk, AppIcons.info),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(icon, size: 15, color: ink),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11.5, height: 1.55, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}