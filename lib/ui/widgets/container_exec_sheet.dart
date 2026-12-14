import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// 容器里跑一条命令（后端是 `sh -c`，一次执行返回输出，不是交互式终端）。
///
/// 同一个面板也服务于项目：传 [projectId] 和 [services] 就变成「选服务再执行」，
/// 手机上敲命令本来就不顺手，所以这里把最近几次的结果留在屏幕上，
/// 方便上下对比；示例命令给了一键填入，省得逐个字母敲。
class ContainerExecSheet extends ConsumerStatefulWidget {
  const ContainerExecSheet({
    super.key,
    required this.id,
    required this.name,
    this.initialCommand,
    this.projectId,
    this.services = const [],
    this.service,
  });

  final String id;
  final String name;

  /// 非空时按项目管理：命令发到 /projects/{id}/exec。
  final int? projectId;

  /// 项目里的服务名，用来做选择胶囊。
  final List<String> services;

  /// 默认选中的服务；不传就用第一个。
  final String? service;

  /// 调试直达时预填并自动执行一次，方便截图；正常入口不传。
  final String? initialCommand;

  @override
  ConsumerState<ContainerExecSheet> createState() => _ContainerExecSheetState();
}

class _ContainerExecSheetState extends ConsumerState<ContainerExecSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _history = <_Run>[];
  bool _running = false;

  static const _samples = <({String label, String command})>[
    (label: '目录', command: 'ls -la'),
    (label: '系统', command: 'uname -a && cat /etc/os-release | head -3'),
    (label: '进程', command: 'ps aux | head -20'),
    (label: '磁盘', command: 'df -h'),
    (label: '环境变量', command: 'env | sort'),
  ];

  // 项目里的服务多数是应用容器，示例换成排障常用的几条。
  static const _projectSamples = <({String label, String command})>[
    (label: '目录', command: 'ls -la'),
    (label: '环境变量', command: 'env | sort'),
    (label: '进程', command: 'ps aux | head -20'),
    (label: '磁盘', command: 'df -h'),
    (label: '连接测试', command: 'wget -q -O- http://127.0.0.1/ | head -5'),
  ];

  bool get _isProject => widget.projectId != null;

  String? _service;

  List<({String label, String command})> get _sampleList =>
      _isProject ? _projectSamples : _samples;

  @override
  void initState() {
    super.initState();
    if (_isProject) {
      _service = widget.service ?? (widget.services.isEmpty ? null : widget.services.first);
    }
    final seed = widget.initialCommand;
    if (seed != null && seed.isNotEmpty) {
      _input.text = seed;
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final cmd = _input.text.trim();
    if (cmd.isEmpty || _running) return;
    setState(() => _running = true);
    String output;
    var failed = false;
    try {
      final api = ref.read(apiProvider)!;
      output = _isProject
          ? await api.execProject(
              widget.projectId!,
              service: _service ?? '',
              command: cmd,
            )
          : await api.execContainer(widget.id, cmd);
      if (output.trim().isEmpty) output = '（命令没有输出）';
    } catch (e) {
      failed = true;
      output = '$e';
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _history.insert(0, _Run(command: cmd, output: output, failed: failed));
      if (_history.length > 8) _history.removeLast();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isProject ? '在项目服务里执行' : '执行命令',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _isProject
                                ? '${widget.name}${_service == null ? '' : ' · $_service'} · 结果会记到操作记录'
                                : '${widget.name} · 在容器内用 sh -c 执行，结果会记到操作记录',
                            maxLines: 2,
                            style: const TextStyle(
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
              if (_isProject && widget.services.isNotEmpty)
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    itemCount: widget.services.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final name = widget.services[i];
                      final active = name == _service;
                      return GestureDetector(
                        onTap: _running
                            ? null
                            : () => setState(() => _service = name),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.accentSoft
                                : AppColors.canvas,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: active ? AppColors.accent : AppColors.line,
                            ),
                          ),
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: active ? AppColors.accent : AppColors.inkMuted,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Expanded(
                child: _history.isEmpty && !_running
                    ? _EmptyHint(onPick: (c) => _input.text = c)
                    : ListView.separated(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                        itemCount: _history.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _RunBlock(
                          run: _history[i],
                          onReuse: (c) => _input.text = c,
                        ),
                      ),
              ),
              if (_history.isEmpty && !_running)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _sampleList)
                        GestureDetector(
                          onTap: () => _input.text = s.command,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.canvas,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Text(
                              s.label,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.line.withValues(alpha: 0.5)),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(
                          children: [
                            const Text(
                              r'$',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.accent,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: _input,
                                minLines: 1,
                                maxLines: 3,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _run(),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.ink,
                                  fontFamily: 'monospace',
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'ls -la',
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  hintStyle: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.inkFaint,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _running ? null : _run,
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _running
                              ? AppColors.curtain
                              : AppColors.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _running ? '执行中…' : '执行',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _running
                                ? AppColors.inkMuted
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Run {
  const _Run({
    required this.command,
    required this.output,
    required this.failed,
  });

  final String command;
  final String output;
  final bool failed;
}

class _RunBlock extends StatelessWidget {
  const _RunBlock({required this.run, required this.onReuse});

  final _Run run;
  final ValueChanged<String> onReuse;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => onReuse(run.command),
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              const Text(
                r'$',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.accent,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  run.command,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkMuted,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFF201C17),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            run.output,
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: run.failed
                  ? const Color(0xFFFFB4A6)
                  : const Color(0xFFEDE4D6),
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const AppIcon(
                AppIcons.terminal,
                size: 22,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '在容器里跑一条命令',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '一次执行、一次返回，适合看目录、查进程、翻日志。需要长时间停留的交互式操作，去网页端用终端更顺手。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}