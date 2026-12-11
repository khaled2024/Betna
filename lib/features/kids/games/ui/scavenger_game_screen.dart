import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme.dart';
import '../../../../core/api/api_keys.dart';
import '../../../../core/storage/storage.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/audio/speak.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import '../data/scavenger_game.dart';
import '../logic/scavenger_ai.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';
import 'soft_game_route.dart';

Route<void> scavengerGameRoute() =>
    softGameRoute(builder: (_) => const ScavengerGameScreen());

/// Real-world camera scavenger hunt powered by Groq Vision.
/// Encourages kids to move around the room, snap objects, and earn stars + pet treats.
class ScavengerGameScreen extends ConsumerStatefulWidget {
  const ScavengerGameScreen({super.key});

  @override
  ConsumerState<ScavengerGameScreen> createState() =>
      _ScavengerGameScreenState();
}

class _ScavengerGameScreenState extends ConsumerState<ScavengerGameScreen> {
  final _picker = ImagePicker();
  final _speaker = ArabicSpeaker();

  late ScavengerMission _mission = nextScavengerMission(null);
  int _solvedCount = 0;
  File? _photo;
  bool _checking = false;
  ScavengerCheckResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    final child = ref.read(activeChildIndexProvider);
    final raw = Storage.read(
      storageKeyForChild(StorageKeys.scavengerScore, child),
    );
    if (raw is num) _solvedCount = raw.toInt();
  }

  @override
  void dispose() {
    _speaker.dispose();
    super.dispose();
  }

  Future<void> _speakMission() async {
    HapticFeedback.selectionClick();
    final ar = ref.read(appCopyProvider).isArabic;
    try {
      await _speaker.speak(ar ? _mission.promptAr : _mission.promptEn);
    } catch (_) {}
  }

  void _nextMission() {
    HapticFeedback.selectionClick();
    _speaker.stop();
    setState(() {
      _mission = nextScavengerMission(_mission.id);
      _photo = null;
      _result = null;
      _error = null;
    });
  }

  Future<void> _capture(ImageSource source) async {
    final copy = ref.read(appCopyProvider);
    final keys = ref.read(apiKeysProvider);
    if (!keys.hasGroq) {
      showGameToast(
        context,
        emoji: '🔑',
        message: copy.t(
          'ماما محتاجة تضيف مفتاح Groq في الإعدادات الأول',
          'Ask a parent to add the Groq key in Settings first',
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        imageQuality: 75,
      );
    } catch (_) {
      if (!mounted) return;
      showGameToast(
        context,
        emoji: '📸',
        message: copy.t(
          'معرفناش نفتح الكاميرا، جرب تختار صورة',
          'Could not open camera, try picking a photo',
        ),
      );
      return;
    }
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    setState(() {
      _photo = file;
      _checking = true;
      _result = null;
      _error = null;
    });

    try {
      final bytes = await file.readAsBytes();
      final b64 = base64Encode(bytes);
      final kidName = ref.read(profilesProvider)[ProfileId.kid]!.name;
      final res = await checkScavengerPhoto(
        apiKey: keys.groqKey,
        mission: _mission,
        kidName: kidName,
        jpegBase64: b64,
      );
      if (!mounted) return;
      setState(() {
        _checking = false;
        _result = res;
      });

      if (res.matched) {
        HapticFeedback.heavyImpact();
        _solvedCount++;
        final child = ref.read(activeChildIndexProvider);
        await Storage.write(
          storageKeyForChild(StorageKeys.scavengerScore, child),
          _solvedCount,
        );
        // Giving a star also automatically rewards the child's Virtual Pet!
        await ref
            .read(starsProvider.notifier)
            .give(
              copy.t(
                'مهمة الكاميرا ${_mission.emoji}',
                'Camera Hunt ${_mission.emoji}',
              ),
            );
      } else {
        HapticFeedback.lightImpact();
      }

      try {
        await _speaker.speak(res.cheer);
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final m = _mission;
    final dark = isDarkOf(context);
    final mInk = dark ? Color.lerp(m.ink, Colors.white, 0.5)! : m.ink;

    return KidsPlayFrame(
      title: copy.t('مستكشف الكاميرا', 'Camera Hunt'),
      world: GameWorld.safari,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Score strip
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0x33F59E0B)
                          : const Color(0xFFFFF3CC),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '⭐ ${copy.t('مهمات ناجحة', 'Found')}: $_solvedCount',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: dark
                            ? const Color(0xFFFFD166)
                            : const Color(0xFF946100),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _checking ? null : _nextMission,
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                  label: Text(
                    copy.t('تحدي تاني', 'New mission'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Mission Card
            Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          Color.lerp(const Color(0xFF282238), m.ink, 0.28)!,
                          Color.lerp(const Color(0xFF1D1829), m.ink, 0.16)!,
                        ]
                      : [Colors.white, m.wash],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: mInk.withValues(alpha: dark ? 0.48 : 0.3),
                  width: 2.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0xFF120E1D)
                        : mInk.withValues(alpha: 0.22),
                    blurRadius: 0,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: dark
                        ? const Color(0x40000000)
                        : mInk.withValues(alpha: 0.14),
                    blurRadius: 18,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: mInk.withValues(alpha: dark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      copy.t('🧭 مهمة الاستكشاف', '🧭 Explorer Quest'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: mInk,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FloatingMotion(
                    distance: 5,
                    child: Text(m.emoji, style: const TextStyle(fontSize: 64)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ar ? m.promptAr : m.promptEn,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: mInk,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: mInk,
                      side: BorderSide(color: mInk.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    onPressed: _speakMission,
                    icon: const Icon(Icons.volume_up_rounded, size: 20),
                    label: Text(
                      copy.t('اسمع المهمة', 'Hear mission'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Photo Preview & AI Result
            if (_photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.file(_photo!, fit: BoxFit.cover, cacheWidth: 800),
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (_checking)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const FloatingMotion(
                      distance: 6,
                      child: Text('🔍', style: TextStyle(fontSize: 46)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      copy.t(
                        'ببص على صورتك الجميلة...',
                        'Looking at your awesome photo...',
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                  ],
                ),
              ),

            if (_result != null)
              EntranceAnimation(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _result!.matched
                        ? (dark
                              ? const Color(0xFF163226)
                              : const Color(0xFFDCFCE7))
                        : (dark
                              ? const Color(0xFF332614)
                              : const Color(0xFFFFF3CD)),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _result!.matched
                          ? const Color(0xFF22A06B)
                          : const Color(0xFFD98B00),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _result!.matched ? '🎉⭐🎉' : '💪🔍',
                        style: const TextStyle(fontSize: 34),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _result!.cheer,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: _result!.matched
                              ? (dark
                                    ? const Color(0xFF8CE0B4)
                                    : const Color(0xFF145C3B))
                              : (dark
                                    ? const Color(0xFFFFD166)
                                    : const Color(0xFF6B4300)),
                          height: 1.4,
                        ),
                      ),
                      if (_result!.matched) ...[
                        const SizedBox(height: 8),
                        Text(
                          copy.t(
                            'كسبت نجمة + أكل لصاحبك الأليف! 🐾',
                            'You earned a star + a treat for your buddy! 🐾',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: dark
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFF1E7A4E),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD63B5C),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],

            const SizedBox(height: 18),

            if (_result?.matched == true)
              GlowButton(
                label: copy.t('المهمة الجاية! 🚀', 'Next mission! 🚀'),
                height: 66,
                colors: const [Color(0xFF22A06B), Color(0xFF36C285)],
                foreground: Colors.white,
                onTap: _nextMission,
              )
            else ...[
              GlowButton(
                label: copy.t('صوّرها بالكاميرا! 📸', 'Snap a photo! 📸'),
                height: 68,
                colors: [m.ink, m.ink.withValues(alpha: 0.8)],
                foreground: Colors.white,
                loading: _checking,
                onTap: _checking ? null : () => _capture(ImageSource.camera),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed:
                    _checking ? null : () => _capture(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(
                  copy.t('أو اختار صورة من المعرض', 'Or pick from gallery'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
