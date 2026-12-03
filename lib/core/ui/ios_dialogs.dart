import 'package:flutter/cupertino.dart';

import '../../app/theme.dart';
import '../../features/settings/logic/app_copy.dart';

/// Cupertino dialogs hard-code the iOS system font, so the app font is set per text.
Text _t(String text) => Text(text, style: const TextStyle(fontFamily: appFont));

Future<bool> showIosConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirm,
  String? cancel,
  bool destructive = false,
}) async {
  final cancelLabel = cancel ?? currentAppCopy().cancel;
  final ok = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: _t(title),
      content: message == null ? null : _t(message),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: _t(cancelLabel)),
        CupertinoDialogAction(
          isDefaultAction: !destructive,
          isDestructiveAction: destructive,
          onPressed: () => Navigator.pop(ctx, true),
          child: _t(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class IosAction<T> {
  const IosAction(this.label, this.value, {this.destructive = false});

  final String label;
  final T value;
  final bool destructive;
}

Future<T?> showIosActionSheet<T>(
  BuildContext context, {
  String? title,
  String? message,
  required List<IosAction<T>> actions,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: title == null ? null : _t(title),
      message: message == null ? null : _t(message),
      actions: [
        for (final a in actions)
          CupertinoActionSheetAction(
            isDestructiveAction: a.destructive,
            onPressed: () => Navigator.pop(ctx, a.value),
            child: _t(a.label),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(ctx),
        child: _t(currentAppCopy().cancel),
      ),
    ),
  );
}
