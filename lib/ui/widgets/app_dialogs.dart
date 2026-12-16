import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// 弹窗语义色调：匹配 HostBox 暖白卡片与语义徽标规范。
enum AppDialogTone { accent, danger, warning, info }

(Color fill, Color ink, Color buttonBg) _toneColors(AppDialogTone tone) =>
    switch (tone) {
      AppDialogTone.danger => (
        AppColors.dangerFill,
        AppColors.dangerInk,
        AppColors.dangerInk,
      ),
      AppDialogTone.warning => (
        AppColors.warnFill,
        AppColors.warnInk,
        AppColors.accent,
      ),
      AppDialogTone.info => (
        AppColors.infoFill,
        AppColors.infoInk,
        AppColors.accent,
      ),
      AppDialogTone.accent => (
        AppColors.accentSoft,
        AppColors.accent,
        AppColors.accent,
      ),
    };

/// 全 App 统一的二次确认弹窗：圆角暖白卡片 + 语义图标块 + 说明 + 双通栏圆角按钮。
Future<bool?> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  String cancelLabel = '取消',
  AppIconData? icon,
  AppDialogTone tone = AppDialogTone.accent,
  String? codeBlock,
  Future<void> Function()? onConfirm,
}) {
  final (fill, ink, buttonBg) = _toneColors(tone);
  final resolvedIcon =
      icon ??
      switch (tone) {
        AppDialogTone.danger => AppIcons.alert,
        AppDialogTone.warning => AppIcons.warning,
        AppDialogTone.info => AppIcons.info,
        AppDialogTone.accent => AppIcons.info,
      };
  return showDialog<bool>(
    context: context,
    barrierColor: AppColors.ink.withValues(alpha: 0.42),
    builder: (ctx) => _AppConfirmDialogBody(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      icon: resolvedIcon,
      iconFill: fill,
      iconInk: ink,
      confirmBg: buttonBg,
      codeBlock: codeBlock,
      onConfirm: onConfirm,
    ),
  );
}

class _AppConfirmDialogBody extends StatefulWidget {
  const _AppConfirmDialogBody({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.icon,
    required this.iconFill,
    required this.iconInk,
    required this.confirmBg,
    this.codeBlock,
    this.onConfirm,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final AppIconData icon;
  final Color iconFill;
  final Color iconInk;
  final Color confirmBg;
  final String? codeBlock;
  final Future<void> Function()? onConfirm;

  @override
  State<_AppConfirmDialogBody> createState() => _AppConfirmDialogBodyState();
}

class _AppConfirmDialogBodyState extends State<_AppConfirmDialogBody> {
  bool _busy = false;

  Future<void> _handleConfirm() async {
    if (_busy) return;
    if (widget.onConfirm == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.onConfirm!();
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.iconFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AppIcon(
                    widget.icon,
                    size: 19,
                    color: widget.iconInk,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              widget.message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            if (widget.codeBlock != null && widget.codeBlock!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: SelectableText(
                  widget.codeBlock!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).pop(false),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(46),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      widget.cancelLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : _handleConfirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.confirmBg,
                      foregroundColor: AppColors.onAccent,
                      minimumSize: const Size.fromHeight(46),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      widget.confirmLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

/// 全 App 统一的单字段输入底部抽屉：顶部抓手 + 图标徽标 + 校验提示横幅 + 双通栏按钮。
Future<String?> showAppInputSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
  required String fieldLabel,
  required String hintText,
  String initialValue = '',
  String confirmLabel = '保存',
  String cancelLabel = '取消',
  AppIconData? icon,
  int? maxLength,
  bool monospace = false,
  String? Function(String value)? validator,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.surface,
  barrierColor: AppColors.ink.withValues(alpha: 0.45),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
  ),
  builder: (_) => _AppInputSheetBody(
    title: title,
    subtitle: subtitle,
    fieldLabel: fieldLabel,
    hintText: hintText,
    initialValue: initialValue,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    icon: icon ?? AppIcons.edit,
    maxLength: maxLength,
    monospace: monospace,
    validator: validator,
  ),
);

class _AppInputSheetBody extends StatefulWidget {
  const _AppInputSheetBody({
    required this.title,
    this.subtitle,
    required this.fieldLabel,
    required this.hintText,
    required this.initialValue,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.icon,
    this.maxLength,
    required this.monospace,
    this.validator,
  });

  final String title;
  final String? subtitle;
  final String fieldLabel;
  final String hintText;
  final String initialValue;
  final String confirmLabel;
  final String cancelLabel;
  final AppIconData icon;
  final int? maxLength;
  final bool monospace;
  final String? Function(String value)? validator;

  @override
  State<_AppInputSheetBody> createState() => _AppInputSheetBodyState();
}

class _AppInputSheetBodyState extends State<_AppInputSheetBody> {
  late final TextEditingController _ctrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _ctrl.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = '内容不能为空');
      return;
    }
    if (widget.validator != null) {
      final err = widget.validator!(trimmed);
      if (err != null && err.isNotEmpty) {
        setState(() => _error = err);
        return;
      }
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _ctrl.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: AppIcon(
                      widget.icon,
                      size: 20,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.dangerInk,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                autofocus: true,
                maxLength: widget.maxLength,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _submit(),
                style: TextStyle(
                  fontSize: widget.monospace ? 14 : 15,
                  fontFamily: widget.monospace ? 'monospace' : null,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  labelText: widget.fieldLabel,
                  hintText: widget.hintText,
                  labelStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkMuted,
                  ),
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkFaint,
                  ),
                  filled: true,
                  fillColor: AppColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.accent,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.canvas,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size.fromHeight(48),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        widget.cancelLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: canSubmit ? _submit : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        minimumSize: const Size.fromHeight(48),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        widget.confirmLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
  }
}
