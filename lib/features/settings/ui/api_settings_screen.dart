import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../logic/app_language_provider.dart';

export 'api_error_view.dart';
export 'settings_nav.dart' show openApiSettings, openAppSettings;

class ApiSettingsScreen extends ConsumerStatefulWidget {
  const ApiSettingsScreen({super.key});

  @override
  ConsumerState<ApiSettingsScreen> createState() => _ApiSettingsScreenState();
}

class _ApiSettingsScreenState extends ConsumerState<ApiSettingsScreen> {
  late final _youtube = TextEditingController(
    text: ref.read(apiKeysProvider).youtube,
  );
  late final _groq = TextEditingController(
    text: ref.read(apiKeysProvider).groq,
  );
  late final _gemini = TextEditingController(
    text: ref.read(apiKeysProvider).gemini,
  );
  late final _cfAccount = TextEditingController(
    text: ref.read(apiKeysProvider).cloudflareAccountId,
  );
  late final _cfToken = TextEditingController(
    text: ref.read(apiKeysProvider).cloudflareToken,
  );

  @override
  void dispose() {
    _youtube.dispose();
    _groq.dispose();
    _gemini.dispose();
    _cfAccount.dispose();
    _cfToken.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(apiKeysProvider.notifier)
        .save(
          youtube: _youtube.text,
          groq: _groq.text,
          gemini: _gemini.text,
          cloudflareAccountId: _cfAccount.text,
          cloudflareToken: _cfToken.text,
        );
    HapticFeedback.lightImpact();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final keys = ref.watch(apiKeysProvider);
    final copy = ref.watch(appCopyProvider);
    return IosPage(
      title: copy.keysTitle,
      subtitle: copy.keysPageSubtitle,
      emoji: '🔑',
      pastel: Pastel.butter,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              EntranceAnimation(
                child: _KeyCard(
                  emoji: '▶️',
                  title: copy.youtubeSearchKeyTitle,
                  colors: const [Color(0xFFFF4E50), Color(0xFFFF8A65)],
                  ready: keys.hasYoutube,
                  controller: _youtube,
                  steps: copy.youtubeKeySteps,
                ),
              ),
              const SizedBox(height: 16),
              EntranceAnimation(
                index: 1,
                child: _KeyCard(
                  emoji: '✨',
                  title: copy.groqKeyTitle,
                  colors: [brandOf(context), Color(0xFF4FACFE)],
                  ready: keys.hasGroq,
                  controller: _groq,
                  placeholder: 'gsk_...',
                  steps: copy.groqKeySteps,
                ),
              ),
              const SizedBox(height: 16),
              EntranceAnimation(
                index: 2,
                child: _KeyCard(
                  emoji: '🎙️',
                  title: copy.geminiKeyTitle,
                  colors: const [Color(0xFF34A853), Color(0xFF4FACFE)],
                  ready: keys.hasGemini,
                  controller: _gemini,
                  placeholder: 'AIza...',
                  steps: copy.geminiKeySteps,
                ),
              ),
              const SizedBox(height: 16),
              EntranceAnimation(
                index: 3,
                child: _KeyCard(
                  emoji: '☁️',
                  title: copy.cloudflareKeyTitle,
                  colors: const [Color(0xFFF6821F), Color(0xFFFFB347)],
                  ready: keys.hasCloudflare,
                  controller: _cfAccount,
                  placeholder: 'Account ID',
                  secondController: _cfToken,
                  secondPlaceholder: 'API Token (Workers AI)',
                  steps: copy.cloudflareKeySteps,
                ),
              ),
              const SizedBox(height: 24),
              GlowButton(label: copy.save, icon: AppIcons.check, onTap: _save),
              const SizedBox(height: 12),
              Text(
                copy.keysSavedLocally,
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedInkOf(context), fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KeyCard extends StatefulWidget {
  const _KeyCard({
    required this.emoji,
    required this.title,
    required this.colors,
    required this.ready,
    required this.controller,
    required this.steps,
    this.placeholder = 'AIza...',
    this.secondController,
    this.secondPlaceholder,
  });

  final String emoji;
  final String title;
  final List<Color> colors;
  final bool ready;
  final TextEditingController controller;
  final List<String> steps;
  final String placeholder;
  final TextEditingController? secondController;
  final String? secondPlaceholder;

  @override
  State<_KeyCard> createState() => _KeyCardState();
}

class _KeyCardState extends State<_KeyCard> {
  var _hidden = true;
  var _showHelp = false;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: cardDecorationOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: widget.colors.first.withValues(alpha: 0.08),
            child: Row(
              children: [
                EmojiIcon(widget.emoji, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: inkOf(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.ready ? copy.keyReadyStatus : copy.keyNeededStatus,
                        style: TextStyle(
                          color: widget.ready ? successColor : warningColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (widget.ready ? successColor : warningColor)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.ready ? copy.keyOnBadge : copy.keyOffBadge,
                    style: TextStyle(
                      color: widget.ready ? successColor : warningColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() => _showHelp = !_showHelp),
                  child: Row(
                    children: [
                      Icon(
                        _showHelp ? AppIcons.close : AppIcons.info,
                        size: 18,
                        color: widget.colors.first,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _showHelp ? copy.hideKeyHelp : copy.showKeyHelp,
                        style: TextStyle(
                          color: widget.colors.first,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showHelp) ...[
                  const SizedBox(height: 8),
                  for (final (i, step) in widget.steps.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.colors.first.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: widget.colors.first,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(fontSize: 14, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
                _keyField(
                  controller: widget.controller,
                  placeholder: widget.placeholder,
                  obscure: widget.secondController == null ? _hidden : false,
                ),
                if (widget.secondController != null) ...[
                  const SizedBox(height: 10),
                  _keyField(
                    controller: widget.secondController!,
                    placeholder: widget.secondPlaceholder ?? '',
                    obscure: _hidden,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyField({
    required TextEditingController controller,
    required String placeholder,
    required bool obscure,
  }) {
    return CupertinoTextField(
      controller: controller,
      obscureText: obscure,
      textDirection: TextDirection.ltr,
      autocorrect: false,
      placeholder: placeholder,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pageBgOf(context),
        borderRadius: BorderRadius.circular(12),
      ),
      suffix: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(minTapSize, minTapSize),
            onPressed: () => setState(() => _hidden = !_hidden),
            child: Icon(_hidden ? AppIcons.eye : AppIcons.eyeOff, size: 18),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(minTapSize, minTapSize),
            onPressed: () async {
              final data = await Clipboard.getData(Clipboard.kTextPlain);
              if (data?.text != null) controller.text = data!.text!.trim();
            },
            child: const Icon(AppIcons.paste, size: 18),
          ),
        ],
      ),
    );
  }
}
