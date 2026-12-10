import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../app/theme.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_copy.dart';
import '../logic/kids_providers.dart';

const pinLength = 4;

typedef _PinValidator = String? Function(String pin);

/// Whether biometric unlock (Fingerprint / Face ID) is enabled on the PIN pad.
final biometricUnlockProvider =
    NotifierProvider<BiometricUnlockNotifier, bool>(BiometricUnlockNotifier.new);

class BiometricUnlockNotifier extends Notifier<bool> {
  @override
  bool build() {
    final saved = Storage.read(StorageKeys.biometricUnlock);
    return saved is bool ? saved : true;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    await Storage.write(StorageKeys.biometricUnlock, enabled);
  }
}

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
    allowBiometric: ref.read(biometricUnlockProvider),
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
  final first = await _askPin(context, title, icon: Icons.lock_open_rounded);
  if (first == null || !context.mounted) return false;
  final second = await _askPin(
    context,
    copy.confirmPinAgain,
    icon: Icons.verified_user_rounded,
    validate: (p) => p == first ? null : copy.pinsDontMatch,
  );
  if (second == null) return false;
  await ref.read(kidSettingsProvider.notifier).setPin(first);
  return true;
}

Future<String?> _askPin(
  BuildContext context,
  String title, {
  IconData icon = Icons.lock_rounded,
  bool allowBiometric = false,
  _PinValidator? validate,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.38),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => _PinDialog(
      title: title,
      icon: icon,
      allowBiometric: allowBiometric,
      validate: validate,
    ),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8 * anim.value, sigmaY: 8 * anim.value),
        child: FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({
    required this.title,
    required this.icon,
    required this.allowBiometric,
    this.validate,
  });

  final String title;
  final IconData icon;
  final bool allowBiometric;
  final _PinValidator? validate;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  final _keyFocus = FocusNode();
  final _auth = LocalAuthentication();
  var _pin = '';
  String? _error;
  var _success = false;
  var _done = false;
  var _canBiometric = false;
  var _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.allowBiometric) _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final available =
          supported && canCheck ? await _auth.getAvailableBiometrics() : const [];
      if (mounted && available.isNotEmpty) {
        setState(() => _canBiometric = true);
      }
    } catch (_) {}
  }

  Future<void> _tryBiometric() async {
    if (_done || _biometricBusy || !_canBiometric) return;
    _biometricBusy = true;
    HapticFeedback.selectionClick();
    try {
      final copy = currentAppCopy();
      final ok = await _auth.authenticate(
        localizedReason: copy.t(
          'افتح قفل الأهل بالبصمة',
          'Unlock parent controls with biometrics',
        ),
        biometricOnly: true,
      );
      if (ok && mounted && !_done) {
        _done = true;
        HapticFeedback.lightImpact();
        setState(() {
          _error = null;
          _success = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 220));
        if (mounted) Navigator.pop(context, '__biometric__');
      }
    } catch (_) {
      // Fall back quietly to manual PIN entry.
    } finally {
      _biometricBusy = false;
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    _keyFocus.dispose();
    super.dispose();
  }

  void _press(String digit) {
    if (_done || _pin.length >= pinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == pinLength) _submit();
  }

  void _backspace() {
    if (_done || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _clear() {
    if (_done || _pin.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _pin = '');
  }

  Future<void> _submit() async {
    final pin = _pin;
    final error = widget.validate?.call(pin);
    if (error != null) {
      HapticFeedback.heavyImpact();
      setState(() => _error = error);
      if (!reduceMotion(context)) await _shake.forward(from: 0);
      if (mounted) setState(() => _pin = '');
      return;
    }
    _done = true;
    HapticFeedback.lightImpact();
    setState(() => _success = true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) Navigator.pop(context, pin);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final char = event.character;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      _press(char);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _backspace();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height && size.height < 560;

    final header = _Header(
      title: widget.title,
      icon: widget.icon,
      filled: _pin.length,
      error: _error,
      success: _success,
      shake: _shake,
    );
    final pad = _Keypad(
      onDigit: _press,
      onBackspace: _backspace,
      onClear: _clear,
      onCancel: () => Navigator.pop(context),
      onBiometric: _canBiometric ? _tryBiometric : null,
      canDelete: _pin.isNotEmpty,
      compact: wide,
    );

    return Focus(
      focusNode: _keyFocus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxWidth: wide ? 640 : 360),
                padding: EdgeInsets.fromLTRB(22, wide ? 18 : 26, 22, 18),
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: brandOf(context).withValues(alpha: 0.12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 40,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: wide
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Expanded(child: header),
                          const SizedBox(width: 20),
                          pad,
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [header, const SizedBox(height: 22), pad],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.icon,
    required this.filled,
    required this.error,
    required this.success,
    required this.shake,
  });

  final String title;
  final IconData icon;
  final int filled;
  final String? error;
  final bool success;
  final Animation<double> shake;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final danger = dangerOf(context);
    final ok = successOf(context);
    final state = success ? ok : (error != null ? danger : brand);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: success
                  ? [ok, ok.withValues(alpha: 0.75)]
                  : error != null
                  ? [danger, danger.withValues(alpha: 0.75)]
                  : brandGradientOf(context),
            ),
            boxShadow: [
              BoxShadow(
                color: state.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              success ? Icons.check_rounded : icon,
              key: ValueKey(success),
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: appFont,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: inkOf(context),
          ),
        ),
        const SizedBox(height: 18),
        AnimatedBuilder(
          animation: shake,
          builder: (context, child) {
            final t = shake.value;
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
                  _PinSlot(filled: i < filled, color: state),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: error == null
              ? const SizedBox(width: double.infinity, height: 22)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: appFont,
                      color: danger,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

}

class _PinSlot extends StatelessWidget {
  const _PinSlot({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      width: 46,
      height: 54,
      decoration: BoxDecoration(
        color: filled
            ? color.withValues(alpha: 0.12)
            : chipColorOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: filled ? color : hairlineOf(context),
          width: filled ? 2 : 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: AnimatedScale(
        scale: filled ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onCancel,
    required this.onBiometric,
    required this.canDelete,
    required this.compact,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onCancel;
  final VoidCallback? onBiometric;
  final bool canDelete;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final key = compact ? 54.0 : 70.0;
    final gap = compact ? 10.0 : 14.0;
    final brand = brandOf(context);
    Widget digit(String d) =>
        _KeyButton(size: key, onTap: () => onDigit(d), label: d);

    Widget row(List<Widget> keys) => Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) SizedBox(width: gap + 8),
            keys[i],
          ],
        ],
      ),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([digit('1'), digit('2'), digit('3')]),
          row([digit('4'), digit('5'), digit('6')]),
          row([digit('7'), digit('8'), digit('9')]),
          row([
            if (onBiometric != null)
              _KeyButton(
                size: key,
                ghost: true,
                onTap: onBiometric!,
                child: Icon(
                  Icons.fingerprint_rounded,
                  size: compact ? 28 : 34,
                  color: brand,
                ),
              )
            else
              _KeyButton(
                size: key,
                ghost: true,
                onTap: onCancel,
                child: Text(
                  currentAppCopy().cancel,
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: mutedInkOf(context),
                  ),
                ),
              ),
            digit('0'),
            _KeyButton(
              size: key,
              ghost: true,
              enabled: canDelete,
              onTap: onBackspace,
              onLongPress: onClear,
              child: Icon(
                Icons.backspace_rounded,
                size: 24,
                color: mutedInkOf(context),
              ),
            ),
          ]),
          if (onBiometric != null)
            TextButton(
              onPressed: onCancel,
              child: Text(
                currentAppCopy().cancel,
                style: TextStyle(
                  fontFamily: appFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: mutedInkOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.size,
    required this.onTap,
    this.onLongPress,
    this.label,
    this.child,
    this.ghost = false,
    this.enabled = true,
  });

  final double size;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? label;
  final Widget? child;
  final bool ghost;
  final bool enabled;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  var _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final base = widget.ghost ? Colors.transparent : chipColorOf(context);
    final fill = _down ? brand.withValues(alpha: 0.16) : base;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: widget.enabled ? 1 : 0.3,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => _set(true) : null,
        onTapUp: widget.enabled ? (_) => _set(false) : null,
        onTapCancel: () => _set(false),
        onTap: widget.enabled ? widget.onTap : null,
        onLongPress: widget.enabled ? widget.onLongPress : null,
        child: AnimatedScale(
          scale: _down ? 0.9 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: widget.size,
            height: widget.size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: widget.ghost
                  ? null
                  : Border.all(
                      color: _down
                          ? brand.withValues(alpha: 0.5)
                          : hairlineOf(context),
                    ),
            ),
            child: widget.child ??
                Text(
                  widget.label!,
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: widget.size * 0.4,
                    fontWeight: FontWeight.w700,
                    color: _down ? brand : inkOf(context),
                    height: 1,
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
