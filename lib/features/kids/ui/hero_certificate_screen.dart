import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../../core/audio/game_sfx.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/utils/dates.dart';
import '../../coloring/logic/kid_art_store.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../profiles/ui/avatar_view.dart';
import '../../settings/logic/app_language_provider.dart';
import '../games/data/jigsaw_game.dart';
import '../games/ui/kids_play_frame.dart';
import '../logic/stars_provider.dart';

class _CertTheme {
  const _CertTheme({
    required this.id,
    required this.emoji,
    required this.labelAr,
    required this.labelEn,
    required this.bgColors,
    required this.borderColor,
    required this.accentColor,
    required this.inkColor,
  });

  final String id;
  final String emoji;
  final String labelAr;
  final String labelEn;
  final List<Color> bgColors;
  final Color borderColor;
  final Color accentColor;
  final Color inkColor;
}

const _certThemes = <_CertTheme>[
  _CertTheme(
    id: 'royal',
    emoji: '👑',
    labelAr: 'ذهبي ملكي',
    labelEn: 'Royal Gold',
    bgColors: [Color(0xFFFFFDF5), Color(0xFFFFF4D6)],
    borderColor: Color(0xFFD99B16),
    accentColor: Color(0xFFB45309),
    inkColor: Color(0xFF3A2300),
  ),
  _CertTheme(
    id: 'space',
    emoji: '🚀',
    labelAr: 'بطل الفضاء',
    labelEn: 'Space Hero',
    bgColors: [Color(0xFF151B42), Color(0xFF23184A)],
    borderColor: Color(0xFF38BDF8),
    accentColor: Color(0xFFFFD54F),
    inkColor: Color(0xFFFFFFFF),
  ),
  _CertTheme(
    id: 'rose',
    emoji: '🌸',
    labelAr: 'نجم الورود',
    labelEn: 'Rose Star',
    bgColors: [Color(0xFFFFF7FA), Color(0xFFFFE4F0)],
    borderColor: Color(0xFFEC4899),
    accentColor: Color(0xFFBE185D),
    inkColor: Color(0xFF4A1530),
  ),
];

const _awardTitles = <(String, String)>[
  ('بطل الألعاب والتعلّم الذكي 🌟', 'Super Learning & Games Hero 🌟'),
  ('أشطر فنان ومبدع في بيتنا 🎨', 'Most Creative Artist in Betna 🎨'),
  ('بطل الصباح والوضوء والأدعية 🕌', 'Morning Routine & Dua Star 🕌'),
  ('عبقري الحروف والأرقام ✏️', 'Letters & Numbers Genius ✏️'),
];

/// Printable & shareable Hero Certificate studio featuring the child's name,
/// live avatar, earned stars, jigsaw medals, 3 luxury themes, Fridge save & WhatsApp share!
class HeroCertificateScreen extends ConsumerStatefulWidget {
  const HeroCertificateScreen({super.key});

  @override
  ConsumerState<HeroCertificateScreen> createState() =>
      _HeroCertificateScreenState();
}

class _HeroCertificateScreenState extends ConsumerState<HeroCertificateScreen> {
  final _certKey = GlobalKey();
  int _themeIdx = 0;
  int _awardIdx = 0;
  bool _busy = false;

  Future<void> _saveToFridge() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.heavyImpact();
    GameSfx.win();
    final copy = ref.read(appCopyProvider);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final png = await captureBoundaryPng(_certKey, pixelRatio: 2.5);
      if (png == null) return;
      final kid = ref.read(profilesProvider)[ProfileId.kid]!;
      await ref.read(kidArtProvider.notifier).save(
            png: png,
            key: 'cert_${DateTime.now().millisecondsSinceEpoch}',
            title: copy.t('شهادة تقدير ${kid.name} 🏆', '${kid.name} Certificate 🏆'),
            source: KidArtSource.studio,
          );
      if (!mounted) return;
      showConfettiBurst(context);
      showAppToast(
        context,
        copy.t(
          'اتحفظت شهادة التقدير على تلاجة بيتنا! 🏆🧲',
          'Hero Certificate saved to Betna Fridge! 🏆🧲',
        ),
        icon: AppIcons.sparkle,
        tone: AppToastTone.success,
        celebrate: true,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        copy.t('معرفناش نحفظ الشهادة دلوقتي', 'Could not save right now'),
        tone: AppToastTone.warning,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareCertificate() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    GameSfx.pop();
    final copy = ref.read(appCopyProvider);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final png = await captureBoundaryPng(_certKey, pixelRatio: 2.5);
      if (png == null) return;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/betna_certificate_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(png, flush: true);
      final kid = ref.read(profilesProvider)[ProfileId.kid]!;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: copy.t(
            'شهادة تقدير للبطل ${kid.name} من تطبيق بيتنا! 🏆⭐',
            'Hero Certificate for ${kid.name} from Betna! 🏆⭐',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        copy.t('معرفناش نشارك الشهادة دلوقتي', 'Could not share right now'),
        tone: AppToastTone.warning,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final stars = ref.watch(starsProvider);
    final jigsawCount = readJigsawStars().length;
    final theme = _certThemes[_themeIdx];
    final award = _awardTitles[_awardIdx];

    return KidsPlayFrame(
      title: copy.t('شهادة تقدير للبطل', 'Hero Certificate'),
      world: GameWorld.royal,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Theme selector pills
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _certThemes.length; i++)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      GameSfx.pop();
                      setState(() => _themeIdx = i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _themeIdx == i
                            ? _certThemes[i].borderColor
                            : cardColorOf(context),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: _certThemes[i].borderColor,
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        '${_certThemes[i].emoji} ${ar ? _certThemes[i].labelAr : _certThemes[i].labelEn}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: _themeIdx == i
                              ? Colors.white
                              : inkOf(context),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 10),

            // Award title quick switcher
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _awardTitles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final sel = i == _awardIdx;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _awardIdx = i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? theme.borderColor.withValues(alpha: 0.18)
                            : cardColorOf(context),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: sel ? theme.borderColor : hairlineOf(context),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        ar ? _awardTitles[i].$1 : _awardTitles[i].$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 14),

            // Capturable Luxury Hero Certificate Card
            RepaintBoundary(
              key: _certKey,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: theme.bgColors,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: theme.borderColor, width: 4),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x30000000),
                      blurRadius: 22,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.borderColor.withValues(alpha: 0.45),
                      width: 1.6,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('✨', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.borderColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                copy.t('🏆 شهادة تقدير فخرية', '🏆 CERTIFICATE'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: theme.accentColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('✨', style: TextStyle(fontSize: 18)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Child's Live Avatar in Golden Ring
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.borderColor,
                            width: 3.5,
                          ),
                        ),
                        child: AvatarView(
                          profile: kid,
                          color: theme.borderColor,
                          size: 78,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        copy.t('تُمنح بكل فخر وحب إلى', 'Proudly awarded to'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.inkColor.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kid.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: theme.inkColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ar ? award.$1 : award.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: theme.accentColor,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Stats strip
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _CertStatBadge(
                            emoji: '⭐',
                            text: copy.t(
                              '${stars.total} نجمة',
                              '${stars.total} Stars',
                            ),
                            border: theme.borderColor,
                            ink: theme.inkColor,
                          ),
                          _CertStatBadge(
                            emoji: '🧩',
                            text: copy.t(
                              '$jigsawCount بازل',
                              '$jigsawCount Jigsaws',
                            ),
                            border: theme.borderColor,
                            ink: theme.inkColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(
                        color: theme.borderColor.withValues(alpha: 0.35),
                        thickness: 1.2,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              copy.t('بيتنا 💖', 'Betna 💖'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: theme.inkColor.withValues(alpha: 0.72),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dateKey(DateTime.now()),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: theme.inkColor.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Share & Save Actions
            Row(
              children: [
                Expanded(
                  child: GlowButton(
                    label: copy.t('مشاركة 📤', 'Share 📤'),
                    height: 56,
                    colors: const [Color(0xFF22C55E), Color(0xFF16A34A)],
                    foreground: Colors.white,
                    loading: _busy,
                    onTap: _busy ? null : _shareCertificate,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlowButton(
                    label: copy.t('حفظ 🧲', 'Save 🧲'),
                    height: 56,
                    colors: const [Color(0xFFF59E0B), Color(0xFFE07A3D)],
                    foreground: Colors.white,
                    loading: _busy,
                    onTap: _busy ? null : _saveToFridge,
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

class _CertStatBadge extends StatelessWidget {
  const _CertStatBadge({
    required this.emoji,
    required this.text,
    required this.border,
    required this.ink,
  });

  final String emoji;
  final String text;
  final Color border;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: border.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: border.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}
