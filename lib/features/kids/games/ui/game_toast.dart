import 'package:flutter/material.dart';

import '../../../../core/ui/app_toast.dart';

/// Unified top toast pill for kids screens & games (delegates to [showAppToast]
/// so every toast across the app shares the exact same visual identity).
void showGameToast(
  BuildContext context, {
  required String emoji,
  required String message,
  Color? accent,
}) {
  showAppToast(
    context,
    message,
    emoji: emoji,
    accent: accent,
    position: AppToastPosition.top,
    duration: const Duration(milliseconds: 2000),
    interactive: false,
  );
}

void dismissGameToast() => dismissAppToast();
