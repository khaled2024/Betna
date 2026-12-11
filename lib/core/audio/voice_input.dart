import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../app/theme.dart';
import '../../features/settings/logic/app_copy.dart';
import '../ui/app_icons.dart';
import '../ui/app_popups.dart';
import '../ui/fancy.dart';

/// Listens once and returns what was said, or null if cancelled.
Future<String?> showVoiceInput(BuildContext context, {String? hint}) {
  HapticFeedback.mediumImpact();
  final resolvedHint = hint ?? currentAppCopy().voiceSpeakHint;
  return showAppBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => _VoiceSheet(hint: resolvedHint),
  );
}

/// Splits "عيش ولبن، وطماطم" into separate items.
List<String> splitSpokenItems(String text) => [
  for (final part in text.split(RegExp(r'[،,\n]|\s+و\s+|\s+و(?=\S)')))
    if (part.trim().isNotEmpty) part.trim(),
];

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({required this.hint});

  final String hint;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> with SingleTickerProviderStateMixin {
  final _speech = SpeechToText();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  var _text = '';
  var _listening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final copy = currentAppCopy();
    final ready = await _speech.initialize(
      onError: (e) {
        if (mounted) setState(() => _error = copy.voiceRetryHint);
      },
      onStatus: (status) {
        if (mounted) setState(() => _listening = status == SpeechToText.listeningStatus);
      },
    );
    if (!mounted) return;
    if (!ready) {
      setState(() => _error = copy.voiceNeedMic);
      return;
    }
    final locales = await _speech.locales();
    final String? localeId;
    if (copy.language.isEnglish) {
      localeId =
          locales.where((l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'en_us').firstOrNull?.localeId ??
          locales.where((l) => l.localeId.toLowerCase().startsWith('en')).firstOrNull?.localeId ??
          'en_US';
    } else {
      localeId =
          locales.where((l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'ar_eg').firstOrNull?.localeId ??
          locales.where((l) => l.localeId.toLowerCase().startsWith('ar')).firstOrNull?.localeId;
    }
    setState(() => _error = null);
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 40),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
      onResult: _onResult,
    );
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    setState(() => _text = result.recognizedWords);
  }

  Future<void> _done() async {
    await _speech.stop();
    if (mounted) Navigator.pop(context, _text.trim().isEmpty ? null : _text.trim());
  }

  @override
  void dispose() {
    _speech.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: GestureDetector(
                onTap: _listening ? _done : _start,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) => Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: _listening ? dangerColor : brandOf(context),
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (_listening)
                          BoxShadow(
                            color: dangerColor.withValues(alpha: 0.35),
                            blurRadius: 10 + 22 * _pulse.value,
                            spreadRadius: 4 + 10 * _pulse.value,
                          ),
                      ],
                    ),
                    child: child,
                  ),
                  child: const Icon(AppIcons.mic, color: Colors.white, size: 46),
                ),
              ),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Text(
                _error ?? (_text.isEmpty ? (_listening ? widget.hint : copy.tapMicToSpeak) : _text),
                key: ValueKey(_error ?? _text),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _text.isEmpty || _error != null ? 16 : 20,
                  height: 1.5,
                  fontWeight: _text.isEmpty ? FontWeight.w500 : FontWeight.w700,
                  color: _error != null ? dangerColor : (_text.isEmpty ? mutedInkOf(context) : inkOf(context)),
                ),
              ),
            ),
            const SizedBox(height: 22),
            GlowButton(label: copy.okGotIt, icon: AppIcons.check, onTap: _text.trim().isEmpty ? null : _done),
          ],
        ),
      ),
    );
  }
}
