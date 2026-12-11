import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../features/settings/logic/app_copy.dart';
import 'app_icons.dart';
import 'motion.dart';

/// Shared corner radius for all centered popups and modal sheets.
const popupRadius = 28.0;

/// Unified scrim color behind all popups, action sheets, and bottom sheets.
Color popupBarrierColorOf(BuildContext context) =>
    Colors.black.withValues(alpha: isDarkOf(context) ? 0.54 : 0.36);

/// Shared card surface decoration for centered popups.
BoxDecoration popupCardDecorationOf(
  BuildContext context, {
  Color? accent,
  double radius = popupRadius,
}) {
  final dark = isDarkOf(context);
  final tint = accent ?? brandOf(context);
  return BoxDecoration(
    color: cardColorOf(context),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: dark ? hairlineOf(context) : tint.withValues(alpha: 0.14),
      width: 1.2,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: dark ? 0.46 : 0.16),
        blurRadius: 36,
        offset: const Offset(0, 16),
      ),
      BoxShadow(
        color: tint.withValues(alpha: dark ? 0.12 : 0.08),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

/// Shared surface decoration for bottom sheets and floating sheets.
BoxDecoration sheetCardDecorationOf(
  BuildContext context, {
  Color? background,
  bool floating = false,
  double radius = popupRadius,
}) {
  final dark = isDarkOf(context);
  return BoxDecoration(
    color: background ?? cardColorOf(context),
    borderRadius: floating
        ? BorderRadius.circular(radius)
        : BorderRadius.vertical(top: Radius.circular(radius)),
    border: Border.all(
      color: dark
          ? hairlineOf(context)
          : brandOf(context).withValues(alpha: 0.10),
      width: 1.1,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: dark ? 0.48 : 0.14),
        blurRadius: 32,
        offset: Offset(0, floating ? 12 : -6),
      ),
    ],
  );
}

/// Unified pill drag handle placed at the top of modal sheets.
class AppSheetDragHandle extends StatelessWidget {
  const AppSheetDragHandle({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4.5,
        decoration: BoxDecoration(
          color: color ?? mutedInkOf(context).withValues(alpha: 0.26),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

/// Shared bottom-sheet frame with unified rounded corners, drag handle, and safe padding.
class AppSheetFrame extends StatelessWidget {
  const AppSheetFrame({
    super.key,
    required this.child,
    this.showDragHandle = true,
    this.floating = false,
    this.backgroundColor,
    this.padding,
  });

  final Widget child;
  final bool showDragHandle;
  final bool floating;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final effectivePadding =
        padding ??
        EdgeInsets.fromLTRB(
          20,
          showDragHandle ? 12 : 20,
          20,
          (bottomInset > 0 ? bottomInset : bottomSafe) + 18,
        );

    final card = Container(
      margin: floating
          ? EdgeInsets.fromLTRB(12, 0, 12, bottomSafe + 12)
          : EdgeInsets.zero,
      decoration: sheetCardDecorationOf(
        context,
        background: backgroundColor,
        floating: floating,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: floating
              ? (padding ?? const EdgeInsets.fromLTRB(18, 12, 18, 18))
              : effectivePadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showDragHandle) ...[
                const AppSheetDragHandle(),
                const SizedBox(height: 14),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );

    if (floating && bottomInset > 0) {
      return AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: card,
      );
    }
    return card;
  }
}

/// Core frosted-blur + spring-scale centered popup route used by all app dialogs.
Future<T?> showAppPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double blurSigma = 8,
}) {
  final reduced = reduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: popupBarrierColorOf(context),
    transitionDuration: Duration(milliseconds: reduced ? 0 : 250),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      if (reduced) return child;
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final sigma = blurSigma * anim.value;
      final content = FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
      if (sigma < 0.05) return content;
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: content,
      );
    },
  );
}

/// Core frosted-blur + slide-up popup route used for floating action sheets & pickers.
Future<T?> showAppSheetPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  double blurSigma = 7,
}) {
  final reduced = reduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: popupBarrierColorOf(context),
    transitionDuration: Duration(milliseconds: reduced ? 0 : 270),
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.bottomCenter,
      child: builder(ctx),
    ),
    transitionBuilder: (ctx, anim, _, child) {
      if (reduced) return child;
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final sigma = blurSigma * anim.value;
      final content = SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.24),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
      if (sigma < 0.05) return content;
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: content,
      );
    },
  );
}

/// Unified modal bottom sheet opener with consistent barrier, shape, and safe area.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool showDragHandle = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool wrapInFrame = false,
  bool floating = false,
  Color? backgroundColor,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: wrapInFrame ? false : showDragHandle,
    barrierColor: popupBarrierColorOf(context),
    backgroundColor: wrapInFrame
        ? Colors.transparent
        : (backgroundColor ?? cardColorOf(context)),
    shape: wrapInFrame
        ? null
        : const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(popupRadius),
            ),
          ),
    clipBehavior: wrapInFrame ? Clip.none : Clip.antiAlias,
    builder: wrapInFrame
        ? (ctx) => AppSheetFrame(
            showDragHandle: showDragHandle,
            floating: floating,
            backgroundColor: backgroundColor,
            child: builder(ctx),
          )
        : builder,
  );
}

/// Reusable centered popup card matching the app's warm clay-card + gradient badge identity.
class AppPopupCard extends StatelessWidget {
  const AppPopupCard({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.emoji,
    this.destructive = false,
    this.accent,
    this.body,
    this.actions = const [],
    this.maxWidth = 370,
  });

  final String title;
  final String? message;
  final IconData? icon;
  final String? emoji;
  final bool destructive;
  final Color? accent;
  final Widget? body;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final danger = dangerOf(context);
    final brand = accent ?? brandOf(context);
    final badgeColor = destructive ? danger : brand;
    final gradientColors = destructive
        ? [danger, Color.lerp(danger, Colors.white, 0.22) ?? danger]
        : accent != null
        ? [accent!, Color.lerp(accent!, Colors.white, 0.24) ?? accent!]
        : brandGradientOf(context);
    final hasBadge = icon != null || emoji != null;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxWidth: maxWidth),
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: popupCardDecorationOf(context, accent: badgeColor),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasBadge) ...[
                      Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: gradientColors,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: badgeColor.withValues(alpha: 0.34),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: emoji != null
                              ? EmojiIcon(emoji!, size: 28)
                              : Icon(icon, color: Colors.white, size: 28),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 19,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    if (message != null && message!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: appFont,
                          fontSize: 14.5,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                    if (body != null) ...[
                      const SizedBox(height: 16),
                      body!,
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      if (actions.length == 1)
                        actions.first
                      else
                        Row(
                          children: [
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(width: 10),
                              Expanded(child: actions[i]),
                            ],
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tactile pill button used inside [AppPopupCard].
class AppPopupButton extends StatelessWidget {
  const AppPopupButton({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.destructive = false,
    this.accent,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;
  final bool destructive;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final danger = dangerOf(context);
    final brand = accent ?? brandOf(context);
    final filled = primary || destructive;
    final fillColor = destructive ? danger : brand;
    final gradient = destructive
        ? [danger, Color.lerp(danger, Colors.white, 0.16) ?? danger]
        : [brand, Color.lerp(brand, Colors.white, dark ? 0.14 : 0.18) ?? brand];

    return Pressable(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: filled ? null : (dark ? chipColorOf(context) : pageBgOf(context)),
          gradient: filled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                )
              : null,
          borderRadius: BorderRadius.circular(24),
          border: filled
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 1,
                )
              : Border.all(color: hairlineOf(context), width: 1.1),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: fillColor.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: appFont,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: filled ? Colors.white : inkOf(context),
          ),
        ),
      ),
    );
  }
}

/// Unified styled text field for centered popups & modal sheets.
class AppDialogField extends StatelessWidget {
  const AppDialogField({
    super.key,
    required this.controller,
    this.placeholder,
    this.suffixText,
    this.prefixIcon,
    this.autofocus = false,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String? placeholder;
  final String? suffixText;
  final IconData? prefixIcon;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final brand = brandOf(context);
    final fill = dark ? chipColorOf(context) : pageBgOf(context);

    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textAlign: textAlign,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      onSubmitted: onSubmitted,
      style: TextStyle(
        fontFamily: appFont,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: inkOf(context),
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: TextStyle(
          fontFamily: appFont,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: mutedInkOf(context),
        ),
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, color: brand, size: 20),
        suffixText: suffixText,
        suffixStyle: TextStyle(
          fontFamily: appFont,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: mutedInkOf(context),
        ),
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: hairlineOf(context), width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: hairlineOf(context), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: brand, width: 1.8),
        ),
      ),
    );
  }
}

/// Unified confirmation popup (replaces raw AlertDialog & CupertinoAlertDialog).
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirm,
  String? cancel,
  bool destructive = false,
  bool showCancel = true,
  IconData? icon,
  String? emoji,
}) async {
  HapticFeedback.selectionClick();
  final cancelLabel = cancel ?? currentAppCopy().cancel;
  final resolvedIcon =
      emoji == null ? (icon ?? (destructive ? AppIcons.trash : AppIcons.info)) : null;

  final ok = await showAppPopup<bool>(
    context: context,
    builder: (ctx) => AppPopupCard(
      title: title,
      message: message,
      icon: resolvedIcon,
      emoji: emoji,
      destructive: destructive,
      actions: [
        if (showCancel)
          AppPopupButton(
            label: cancelLabel,
            onTap: () => Navigator.pop(ctx, false),
          ),
        AppPopupButton(
          label: confirm,
          primary: !destructive,
          destructive: destructive,
          onTap: () => Navigator.pop(ctx, true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Unified single-input text/number prompt popup.
/// Owns its [TextEditingController] internally so it never disposes mid-animation.
Future<String?> showAppTextPrompt(
  BuildContext context, {
  required String title,
  String? message,
  String initialValue = '',
  String? placeholder,
  String? suffixText,
  String? confirm,
  String? cancel,
  IconData? icon,
  String? emoji,
  TextInputType? keyboardType,
  TextAlign textAlign = TextAlign.start,
  TextCapitalization textCapitalization = TextCapitalization.none,
  bool trim = true,
}) {
  final copy = currentAppCopy();
  return showAppPopup<String>(
    context: context,
    builder: (_) => _TextPromptDialog(
      title: title,
      message: message,
      initialValue: initialValue,
      placeholder: placeholder,
      suffixText: suffixText,
      confirm: confirm ?? copy.save,
      cancel: cancel ?? copy.cancel,
      icon: emoji == null ? (icon ?? AppIcons.edit) : null,
      emoji: emoji,
      keyboardType: keyboardType,
      textAlign: textAlign,
      textCapitalization: textCapitalization,
      trim: trim,
    ),
  );
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.message,
    required this.initialValue,
    required this.placeholder,
    required this.suffixText,
    required this.confirm,
    required this.cancel,
    required this.icon,
    required this.emoji,
    required this.keyboardType,
    required this.textAlign,
    required this.textCapitalization,
    required this.trim,
  });

  final String title;
  final String? message;
  final String initialValue;
  final String? placeholder;
  final String? suffixText;
  final String confirm;
  final String cancel;
  final IconData? icon;
  final String? emoji;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final bool trim;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text;
    Navigator.pop(context, widget.trim ? raw.trim() : raw);
  }

  @override
  Widget build(BuildContext context) {
    return AppPopupCard(
      title: widget.title,
      message: widget.message,
      icon: widget.icon,
      emoji: widget.emoji,
      body: AppDialogField(
        controller: _controller,
        autofocus: true,
        placeholder: widget.placeholder,
        suffixText: widget.suffixText,
        keyboardType: widget.keyboardType,
        textAlign: widget.textAlign,
        textCapitalization: widget.textCapitalization,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        AppPopupButton(
          label: widget.cancel,
          onTap: () => Navigator.pop(context),
        ),
        AppPopupButton(
          label: widget.confirm,
          primary: true,
          onTap: _submit,
        ),
      ],
    );
  }
}

/// Field configuration for [showAppFieldsDialog].
class AppFieldSpec {
  const AppFieldSpec({
    this.initialValue = '',
    this.placeholder,
    this.suffixText,
    this.prefixIcon,
    this.autofocus = false,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
  });

  final String initialValue;
  final String? placeholder;
  final String? suffixText;
  final IconData? prefixIcon;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
}

/// Unified multi-field popup dialog that owns and disposes its controllers safely.
/// Returns the entered text for each field in order, or `null` if cancelled.
Future<List<String>?> showAppFieldsDialog(
  BuildContext context, {
  required String title,
  String? message,
  required List<AppFieldSpec> fields,
  String? confirm,
  String? cancel,
  IconData? icon,
  String? emoji,
}) {
  final copy = currentAppCopy();
  return showAppPopup<List<String>>(
    context: context,
    builder: (_) => _FieldsDialog(
      title: title,
      message: message,
      fields: fields,
      confirm: confirm ?? copy.save,
      cancel: cancel ?? copy.cancel,
      icon: emoji == null ? (icon ?? AppIcons.edit) : null,
      emoji: emoji,
    ),
  );
}

class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({
    required this.title,
    required this.message,
    required this.fields,
    required this.confirm,
    required this.cancel,
    required this.icon,
    required this.emoji,
  });

  final String title;
  final String? message;
  final List<AppFieldSpec> fields;
  final String confirm;
  final String cancel;
  final IconData? icon;
  final String? emoji;

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  late final List<TextEditingController> _controllers = [
    for (final f in widget.fields) TextEditingController(text: f.initialValue),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    Navigator.pop(context, [for (final c in _controllers) c.text]);
  }

  @override
  Widget build(BuildContext context) {
    return AppPopupCard(
      title: widget.title,
      message: widget.message,
      icon: widget.icon,
      emoji: widget.emoji,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            AppDialogField(
              controller: _controllers[i],
              autofocus: widget.fields[i].autofocus,
              placeholder: widget.fields[i].placeholder,
              suffixText: widget.fields[i].suffixText,
              prefixIcon: widget.fields[i].prefixIcon,
              keyboardType: widget.fields[i].keyboardType,
              textAlign: widget.fields[i].textAlign,
              textCapitalization: widget.fields[i].textCapitalization,
              onSubmitted: i == widget.fields.length - 1 ? (_) => _submit() : null,
            ),
          ],
        ],
      ),
      actions: [
        AppPopupButton(
          label: widget.cancel,
          onTap: () => Navigator.pop(context),
        ),
        AppPopupButton(
          label: widget.confirm,
          primary: true,
          onTap: _submit,
        ),
      ],
    );
  }
}

/// Unified multi-field / custom-body popup dialog.
Future<bool> showAppFormDialog(
  BuildContext context, {
  required String title,
  String? message,
  required WidgetBuilder bodyBuilder,
  String? confirm,
  String? cancel,
  IconData? icon,
  String? emoji,
}) async {
  final copy = currentAppCopy();
  final ok = await showAppPopup<bool>(
    context: context,
    builder: (ctx) => AppPopupCard(
      title: title,
      message: message,
      icon: icon,
      emoji: emoji,
      body: bodyBuilder(ctx),
      actions: [
        AppPopupButton(
          label: cancel ?? copy.cancel,
          onTap: () => Navigator.pop(ctx, false),
        ),
        AppPopupButton(
          label: confirm ?? copy.save,
          primary: true,
          onTap: () => Navigator.pop(ctx, true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Unified frosted loading popup. Close via `Navigator.pop(context)`.
Future<void> showAppLoadingDialog(
  BuildContext context, {
  required String message,
  IconData? icon,
}) {
  return showAppPopup<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final brand = brandOf(ctx);
      return PopScope(
        canPop: false,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 24,
                  ),
                  decoration: popupCardDecorationOf(ctx),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: brand.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: brand.withValues(alpha: 0.22),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: CupertinoActivityIndicator(
                          radius: 13,
                          color: brand,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: appFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: inkOf(ctx),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Single option item for [showAppActionSheet] / [showIosActionSheet].
class IosAction<T> {
  const IosAction(
    this.label,
    this.value, {
    this.destructive = false,
    this.icon,
    this.emoji,
    this.subtitle,
    this.selected = false,
  });

  final String label;
  final T value;
  final bool destructive;
  final IconData? icon;
  final String? emoji;
  final String? subtitle;
  final bool selected;
}

/// Unified floating brand action sheet (replaces raw CupertinoActionSheet).
Future<T?> showAppActionSheet<T>(
  BuildContext context, {
  String? title,
  String? message,
  required List<IosAction<T>> actions,
  String? cancel,
}) {
  HapticFeedback.selectionClick();
  final cancelLabel = cancel ?? currentAppCopy().cancel;

  return showAppSheetPopup<T>(
    context: context,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      final maxHeight = MediaQuery.sizeOf(ctx).height * 0.68;
      final brand = brandOf(ctx);
      final danger = dangerOf(ctx);
      final dark = isDarkOf(ctx);

      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottom + 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight + 80),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: Container(
                    decoration: sheetCardDecorationOf(ctx, floating: true),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 10),
                        const AppSheetDragHandle(),
                        if (title != null || message != null) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                            child: Column(
                              children: [
                                if (title != null)
                                  Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: appFont,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: inkOf(ctx),
                                    ),
                                  ),
                                if (message != null) ...[
                                  if (title != null) const SizedBox(height: 4),
                                  Text(
                                    message,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: appFont,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.4,
                                      color: mutedInkOf(ctx),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: hairlineOf(ctx),
                          ),
                        ] else
                          const SizedBox(height: 8),
                        Flexible(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < actions.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      indent: 18,
                                      endIndent: 18,
                                      color: hairlineOf(ctx),
                                    ),
                                  _ActionSheetTile<T>(
                                    action: actions[i],
                                    brand: brand,
                                    danger: danger,
                                    dark: dark,
                                    onTap: () =>
                                        Navigator.pop(ctx, actions[i].value),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Pressable(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    height: 54,
                    decoration: sheetCardDecorationOf(
                      ctx,
                      floating: true,
                      radius: 24,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cancelLabel,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: mutedInkOf(ctx),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ActionSheetTile<T> extends StatelessWidget {
  const _ActionSheetTile({
    required this.action,
    required this.brand,
    required this.danger,
    required this.dark,
    required this.onTap,
  });

  final IosAction<T> action;
  final Color brand;
  final Color danger;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = action.destructive
        ? danger
        : action.selected
        ? brand
        : inkOf(context);
    final hasLeading = action.icon != null || action.emoji != null;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      splashColor: Colors.transparent,
      highlightColor: (action.destructive ? danger : brand).withValues(
        alpha: dark ? 0.14 : 0.08,
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        color: action.selected
            ? brand.withValues(alpha: dark ? 0.14 : 0.08)
            : Colors.transparent,
        child: Row(
          mainAxisAlignment: hasLeading || action.selected
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            if (hasLeading) ...[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: (action.destructive ? danger : brand).withValues(
                    alpha: dark ? 0.20 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: action.emoji != null
                    ? EmojiIcon(action.emoji!, size: 19)
                    : Icon(
                        action.icon,
                        color: action.destructive ? danger : brand,
                        size: 19,
                      ),
              ),
              const SizedBox(width: 12),
            ],
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: hasLeading || action.selected
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    action.label,
                    textAlign: hasLeading || action.selected
                        ? TextAlign.start
                        : TextAlign.center,
                    style: TextStyle(
                      fontFamily: appFont,
                      fontSize: 16,
                      fontWeight: action.destructive || action.selected
                          ? FontWeight.w800
                          : FontWeight.w700,
                      color: tint,
                    ),
                  ),
                  if (action.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      action.subtitle!,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 12.5,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (action.selected) ...[
              const SizedBox(width: 10),
              Icon(AppIcons.checkCircle, color: brand, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}
