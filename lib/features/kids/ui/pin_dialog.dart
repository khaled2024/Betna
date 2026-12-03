import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_copy.dart';
import '../logic/kids_providers.dart';

const pinLength = 4;

typedef _PinValidator = String? Function(String pin);

/// Asks for the parent PIN. If no PIN exists yet, asks to create one first.
Future<bool> requestParentPin(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(kidSettingsProvider.notifier);
  final copy = currentAppCopy();
  if (!ref.read(kidSettingsProvider).hasPin) {
    return _createPin(context, ref, copy.createNewPin);
  }

  final pin = await _askPin(
    context,
    copy.momPin,
    validate: (p) => settings.checkPin(p) ? null : copy.wrongPin,
  );
  return pin != null;
}

Future<void> changeParentPin(BuildContext context, WidgetRef ref) async {
  final copy = currentAppCopy();
  if (await _createPin(context, ref, copy.newPinTitle) && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(copy.pinChanged)));
  }
}

Future<bool> _createPin(
  BuildContext context,
  WidgetRef ref,
  String title,
) async {
  final copy = currentAppCopy();
  final first = await _askPin(context, title);
  if (first == null || !context.mounted) return false;
  final second = await _askPin(
    context,
    copy.confirmPinAgain,
    validate: (p) => p == first ? null : copy.pinsDontMatch,
  );
  if (second == null) return false;
  await ref.read(kidSettingsProvider.notifier).setPin(first);
  return true;
}

Future<String?> _askPin(
  BuildContext context,
  String title, {
  _PinValidator? validate,
}) => showCupertinoDialog<String>(
  context: context,
  builder: (_) => _PinDialog(title: title, validate: validate),
);

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.title, this.validate});

  final String title;
  final _PinValidator? validate;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String? _error;
  var _done = false;

  @override
  void dispose() {
    _shake.dispose();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    HapticFeedback.selectionClick();
    setState(() => _error = null);
    if (value.length == pinLength) _submit();
  }

  void _submit() {
    final pin = _controller.text;
    if (_done || pin.length != pinLength) return;
    final error = widget.validate?.call(pin);
    if (error != null) {
      HapticFeedback.heavyImpact();
      setState(() => _error = error);
      _controller.clear();
      if (!reduceMotion(context)) _shake.forward(from: 0);
      return;
    }
    _done = true;
    Navigator.pop(context, pin);
  }

  @override
  Widget build(BuildContext context) {
    final filled = _controller.text.length;
    return CupertinoAlertDialog(
      title: Text(widget.title, style: const TextStyle(fontFamily: appFont)),
      content: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _focus.requestFocus,
              child: AnimatedBuilder(
                animation: _shake,
                builder: (context, child) {
                  final t = _shake.value;
                  return Transform.translate(
                    offset: Offset(sin(t * pi * 5) * 12 * (1 - t), 0),
                    child: child,
                  );
                },
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < pinLength; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          width: i < filled ? 16 : 14,
                          height: i < filled ? 16 : 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < filled
                                ? brandOf(context)
                                : Colors.transparent,
                            border: Border.all(
                              color: _error != null
                                  ? dangerColor
                                  : brandOf(context),
                              width: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: dangerColor,
                          fontSize: 13,
                        ),
                      ),
                    ),
            ),
            // Invisible field that drives the number pad.
            SizedBox(
              height: 1,
              child: Opacity(
                opacity: 0,
                child: CupertinoTextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: pinLength,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: _onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(
            currentAppCopy().cancel,
            style: const TextStyle(fontFamily: appFont),
          ),
        ),
      ],
    );
  }
}
