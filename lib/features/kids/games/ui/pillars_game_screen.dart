import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

class _IslamPillar {
  const _IslamPillar({
    required this.order,
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.color,
  });

  final int order; // 1..5
  final String emoji;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final Color color;
}

const _pillars = <_IslamPillar>[
  _IslamPillar(
    order: 1,
    emoji: '☝️',
    titleAr: 'الشهادتان',
    titleEn: 'Shahada',
    descAr: 'أشهد أن لا إله إلا الله وأن محمداً رسول الله',
    descEn: 'Believing in Allah and Prophet Muhammad ﷺ',
    color: Color(0xFF7C4DFF),
  ),
  _IslamPillar(
    order: 2,
    emoji: '🕌',
    titleAr: 'الصلاة',
    titleEn: 'Prayer',
    descAr: 'نصلي ٥ صلوات كل يوم بحب وخشوع',
    descEn: 'Praying 5 times every day',
    color: Color(0xFF16A34A),
  ),
  _IslamPillar(
    order: 3,
    emoji: '🪙',
    titleAr: 'الزكاة',
    titleEn: 'Zakat',
    descAr: 'نساعد الفقراء والمحتاجين بقلب كريم',
    descEn: 'Sharing and helping those in need',
    color: Color(0xFFF59E0B),
  ),
  _IslamPillar(
    order: 4,
    emoji: '🌙',
    titleAr: 'صوم رمضان',
    titleEn: 'Fasting',
    descAr: 'نصوم شهر رمضان الكريم تقرباً لله',
    descEn: 'Fasting during the blessed month of Ramadan',
    color: Color(0xFF2563EB),
  ),
  _IslamPillar(
    order: 5,
    emoji: '🕋',
    titleAr: 'حج البيت',
    titleEn: 'Hajj',
    descAr: 'زيارة الكعبة المشرفة لمن استطاع',
    descEn: 'Visiting the Kaaba in Makkah',
    color: Color(0xFFE11D48),
  ),
];

/// Interactive Pillars of Islam game: build the 5 golden pillars in order!
class PillarsGameScreen extends ConsumerStatefulWidget {
  const PillarsGameScreen({super.key});

  @override
  ConsumerState<PillarsGameScreen> createState() => _PillarsGameScreenState();
}

class _PillarsGameScreenState extends ConsumerState<PillarsGameScreen> {
  late List<_IslamPillar> _tray;
  final List<_IslamPillar> _placed = [];
  _IslamPillar? _lastInfo;
  int? _wrongOrder;
  Timer? _wrongTimer;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    _wrongTimer?.cancel();
    super.dispose();
  }

  void _reset() {
    _placed.clear();
    _lastInfo = null;
    _wrongOrder = null;
    _tray = List<_IslamPillar>.of(_pillars)..shuffle(math.Random());
  }

  Future<void> _tryPlace(_IslamPillar pillar) async {
    final copy = ref.read(appCopyProvider);
    final nextOrder = _placed.length + 1;
    if (pillar.order != nextOrder) {
      HapticFeedback.lightImpact();
      _wrongTimer?.cancel();
      setState(() => _wrongOrder = pillar.order);
      _wrongTimer = Timer(const Duration(milliseconds: 480), () {
        if (mounted) setState(() => _wrongOrder = null);
      });
      showGameToast(
        context,
        emoji: '✨',
        message: copy.t(
          'فكّر تاني! إيه الركن رقم $nextOrder؟',
          'Try again! Which is pillar #$nextOrder?',
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _placed.add(pillar);
      _tray.remove(pillar);
      _lastInfo = pillar;
      _wrongOrder = null;
    });

    if (_placed.length == _pillars.length) {
      HapticFeedback.heavyImpact();
      showConfettiBurst(context);
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('أركان الإسلام 🕌', 'Pillars of Islam 🕌'));
      } catch (_) {}
      if (!mounted) return;
      showAppToast(
        context,
        copy.t(
          'ما شاء الله! بنيت أركان الإسلام الخمسة 🕌⭐',
          'MashaAllah! You built all 5 Pillars of Islam 🕌⭐',
        ),
        celebrate: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final done = _placed.length == _pillars.length;
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: copy.t('أركان الإسلام', 'Pillars of Islam'),
      world: GameWorld.crescent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            KidsRoundDots(
              filled: _placed.length,
              total: _pillars.length,
              color: const Color(0xFF0D9488),
            ),
            const SizedBox(height: 8),

            // Royal Courtyard Stage with 5 Rising Golden Columns
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF0F3D6E),
                      Color(0xFF0C2A57),
                      Color(0xFF081D40),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.72),
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF061630),
                      blurRadius: 0,
                      offset: Offset(0, 6),
                    ),
                    BoxShadow(
                      color: Color(0x380E2C7A),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🌙', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            done
                                ? copy.t(
                                    'أركان الإسلام الخمسة ✨',
                                    'The 5 Pillars of Islam ✨',
                                  )
                                : copy.t(
                                    'رتّب الركن رقم ${_placed.length + 1} من ٥',
                                    'Pick Pillar #${_placed.length + 1} of 5',
                                  ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFFFE59E),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('✨', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                    if (_lastInfo != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFFFE082).withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        child: Text(
                          '${_lastInfo!.emoji} ${ar ? _lastInfo!.descAr : _lastInfo!.descEn}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    // 5 Rising Golden Columns
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: _GoldenPillarColumn(
                              index: i + 1,
                              pillar: i < _placed.length ? _placed[i] : null,
                              arabic: ar,
                            ),
                          ),
                        ],
                      ],
                    ),
                    // Marble courtyard floor plinth
                    Container(
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFB57A16),
                            Color(0xFFFFE082),
                            Color(0xFFB57A16),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (done)
              GlowButton(
                label: copy.t('العب تاني! 🕌', 'Play again! 🕌'),
                height: 60,
                colors: const [Color(0xFFFFB300), Color(0xFFF59E0B)],
                foreground: const Color(0xFF2B1C00),
                onTap: () => setState(_reset),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final p in _tray)
                    Pressable(
                      onTap: () => _tryPlace(p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: _wrongOrder == p.order
                              ? (dark
                                    ? const Color(0xFF3E1824)
                                    : const Color(0xFFFFE4E6))
                              : cardColorOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _wrongOrder == p.order
                                ? const Color(0xFFEF4444)
                                : p.color.withValues(alpha: dark ? 0.65 : 0.45),
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _wrongOrder == p.order
                                  ? const Color(0xFFB91C1C)
                                  : (dark
                                        ? const Color(0xFF101320)
                                        : p.color.withValues(alpha: 0.28)),
                              blurRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(p.emoji, style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 8),
                            Text(
                              ar ? p.titleAr : p.titleEn,
                              style: TextStyle(
                                color: dark
                                    ? Color.lerp(p.color, Colors.white, 0.42)
                                    : p.color,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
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

class _GoldenPillarColumn extends StatelessWidget {
  const _GoldenPillarColumn({
    required this.index,
    required this.pillar,
    required this.arabic,
  });

  final int index;
  final _IslamPillar? pillar;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final placed = pillar != null;
    final reduced = reduceMotion(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          duration: Duration(milliseconds: reduced ? 0 : 350),
          curve: Curves.easeOutBack,
          scale: placed ? 1.0 : 0.86,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: placed
                  ? pillar!.color
                  : Colors.white.withValues(alpha: 0.14),
              border: Border.all(
                color: placed
                    ? const Color(0xFFFFE082)
                    : Colors.white.withValues(alpha: 0.32),
                width: 2.5,
              ),
              boxShadow: placed
                  ? [
                      BoxShadow(
                        color: const Color(0xFFFFD54F).withValues(alpha: 0.4),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: placed
                ? Text(pillar!.emoji, style: const TextStyle(fontSize: 24))
                : Text(
                    '$index',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        // Decorative capital molding
        if (placed)
          Container(
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFB57A16),
                  Color(0xFFFFEEAA),
                  Color(0xFFB57A16),
                ],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        AnimatedContainer(
          duration: Duration(milliseconds: reduced ? 0 : 450),
          curve: Curves.easeOutBack,
          height: placed ? 112 : 28,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: placed
                  ? const [
                      Color(0xFFC28214),
                      Color(0xFFFFE599),
                      Color(0xFFFFF3C4),
                      Color(0xFFC28214),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.18),
                    ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: placed
              ? Text(
                  arabic ? pillar!.titleAr : pillar!.titleEn,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF3A2400),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}
