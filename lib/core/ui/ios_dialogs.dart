import 'package:flutter/material.dart';

import 'app_popups.dart';

export 'app_popups.dart';

/// Unified confirmation popup across the app (delegates to [showAppConfirm]).
Future<bool> showIosConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirm,
  String? cancel,
  bool destructive = false,
  bool showCancel = true,
  IconData? icon,
  String? emoji,
}) {
  return showAppConfirm(
    context,
    title: title,
    message: message,
    confirm: confirm,
    cancel: cancel,
    destructive: destructive,
    showCancel: showCancel,
    icon: icon,
    emoji: emoji,
  );
}

/// Unified floating brand action sheet across the app (delegates to [showAppActionSheet]).
Future<T?> showIosActionSheet<T>(
  BuildContext context, {
  String? title,
  String? message,
  required List<IosAction<T>> actions,
  String? cancel,
}) {
  return showAppActionSheet<T>(
    context,
    title: title,
    message: message,
    actions: actions,
    cancel: cancel,
  );
}
