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
import 'kids_play_frame.dart';

class _ShadowItem {
  const _ShadowItem(this.id, this.emoji, this.ar, this.en);

  final String id;
  final String emoji;
  final String ar;
  final String en;
}

class _ShadowTheme {
  const _ShadowTheme(this.emoji, this.ar, this.en, this.items);

  final String emoji;
  final String ar;
  final String en;
  final List<_ShadowItem> items;
}

const _shadowRounds = <_ShadowTheme>[
  _ShadowTheme('🐾', 'الحيوانات', 'Animals', [
    _ShadowItem('duck', '🦆', 'بطة', 'Duck'),
    _ShadowItem('cat', '🐱', 'قطة', 'Cat'),
    _ShadowItem('elephant', '🐘', 'فيل', 'Elephant'),
    _ShadowItem('butterfly', '🦋', 'فراشة', 'Butterfly'),
  ]),
  _ShadowTheme('🍓', 'الفواكه', 'Fruits', [
    _ShadowItem('apple', '🍎', 'تفاحة', 'Apple'),
    _ShadowItem('banana', '🍌', 'موزة', 'Banana'),
    _ShadowItem('watermelon', '🍉', 'بطيخة', 'Melon'),
    _ShadowItem('strawberry', '🍓', 'فراولة', 'Berry'),
  ]),
  _ShadowTheme('🚀', 'المواصلات', 'Vehicles', [
    _ShadowItem('rocket', '🚀', 'صاروخ', 'Rocket'),
    _ShadowItem('plane', '✈️', 'طيارة', 'Plane'),
    _ShadowItem('car', '🚗', 'عربية', 'Car'),
    _ShadowItem('boat', '⛵', 'مركب', 'Boat'),
  ]),
  _ShadowTheme('🌊', 'عالم البحر', 'Ocean', [
    _ShadowItem('whale', '🐳', 'حوت', 'Whale'),
    _ShadowItem('octopus', '🐙', 'أخطبوط', 'Octopus'),
    _ShadowItem('crab', '🦀', 'سلطعون', 'Crab'),
    _ShadowItem('turtle', '🐢', 'سلحفاة', 'Turtle'),
  ]),
  _ShadowTheme('🌤️', 'الطبيعة', 'Nature', [
    _ShadowItem('sun', '☀️', 'شمس', 'Sun'),
    _ShadowItem('tree', '🌳', 'شجرة', 'Tree'),
    _ShadowItem('flower', '🌻', 'وردة', 'Flower'),
    _ShadowItem('umbrella', '☂️', 'شمسية', 'Umbrella'),
  ]),
];

/// Shadow Match game: drag OR tap each colorful character onto its spotlight shadow!
class ShadowMatchGameScreen extends ConsumerStatefulWidget {
  const ShadowMatchGameScreen({super.key});

  @override
  ConsumerState<ShadowMatchGameScreen> createState() =>
      _ShadowMatchGameScreenState();
}

class _ShadowMatchGameScreenState extends ConsumerState<ShadowMatchGameScreen> {
  int _round = 0;
  late List<_ShadowItem> _shadows;
  late List<_ShadowItem> _choices;
  final Set<String> _matched = {};
  String? _selectedId;
  String? _wrongId;
  Timer? _wrongTimer;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _loadRound(0);
  }

  @override
  void dispose() {
    _wrongTimer?.cancel();
    super.dispose();
  }

  void _loadRound(int idx) {
    final rng = math.Random(idx + 11);
    _round = idx % _shadowRounds.length;
    final items = _shadowRounds[_round].items;
    _shadows = List<_ShadowItem>.of(items);
    _choices = List<_ShadowItem>.of(items)..shuffle(rng);
    _matched.clear();
    _selectedId = null;
    _wrongId = null;
  }

  Future<void> _onMatched(_ShadowItem item) async {
    if (_matched.contains(item.id)) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _matched.add(item.id);
      if (_selectedId == item.id) _selectedId = null;
      _wrongId = null;
      _streak += 1;
    });
    if (_matched.length == _shadows.length) {
      HapticFeedback.heavyImpact();
      final copy = ref.read(appCopyProvider);
      showConfettiBurst(context);
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('أين ظلّي؟ 🦆', 'Shadow Match 🦆'));
      } catch (_) {}
      if (!mounted) return;
      showAppToast(
        context,
        copy.t(
          'شطور! لقيت كل الظلال وكسبت نجمة 🌟',
          'Awesome! Matched every shadow + a star 🌟',
        ),
        celebrate: true,
      );
    }
  }

  void _tapShadow(_ShadowItem target) {
    if (_matched.contains(target.id)) return;
    final sel = _selectedId;
    if (sel == null) {
      HapticFeedback.selectionClick();
      return;
    }
    if (sel == target.id) {
      _onMatched(target);
    } else {
      HapticFeedback.lightImpact();
      _wrongTimer?.cancel();
      setState(() {
        _wrongId = target.id;
        _streak = 0;
      });
      _wrongTimer = Timer(const Duration(milliseconds: 480), () {
        if (mounted) setState(() => _wrongId = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final done = _matched.length == _shadows.length;
    final dark = isDarkOf(context);
    final theme = _shadowRounds[_round];

    return KidsPlayFrame(
      title: copy.t('أين ظلّي؟', 'Where’s My Shadow?'),
      world: GameWorld.safari,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KidsRoundDots(
                  filled: _matched.length,
                  total: _shadows.length,
                  color: const Color(0xFFE68A1E),
                ),
                if (_streak >= 2) ...[
                  const SizedBox(width: 8),
                  ArcadeStreakBadge(streak: _streak),
                ],
              ],
            ),
            const SizedBox(height: 6),
            ArcadePromptPill(
              emoji: theme.emoji,
              text: _selectedId != null
                  ? copy.t(
                      'اضغط على الظل الصح للصورة! 👇',
                      'Tap the matching shadow! 👇',
                    )
                  : copy.t(
                      '${theme.ar}: اسحب أو اختار كل صورة لظلّها!',
                      '${theme.en}: Drag or tap each picture onto its shadow!',
                    ),
              accent: const Color(0xFFE68A1E),
            ),
            const SizedBox(height: 12),

            // Shadow Targets Spotlight Grid
            Expanded(
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _shadows.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.08,
                ),
                itemBuilder: (_, i) {
                  final item = _shadows[i];
                  final isMatched = _matched.contains(item.id);
                  final isWrong = _wrongId == item.id;
                  return DragTarget<String>(
                    onWillAcceptWithDetails: (d) => d.data == item.id,
                    onAcceptWithDetails: (_) => _onMatched(item),
                    builder: (context, candidate, rejected) {
                      final hovering = candidate.isNotEmpty;
                      final borderColor = isMatched
                          ? const Color(0xFF22C55E)
                          : isWrong
                          ? const Color(0xFFEF4444)
                          : hovering
                          ? const Color(0xFFF59E0B)
                          : (_selectedId != null
                                ? const Color(0xFFE68A1E).withValues(alpha: 0.6)
                                : (dark
                                      ? const Color(0xFF3E354E)
                                      : const Color(0xFFECDDC2)));
                      final lipColor = isMatched
                          ? const Color(0xFF15803D)
                          : isWrong
                          ? const Color(0xFFB91C1C)
                          : hovering
                          ? const Color(0xFFB45309)
                          : (dark
                                ? const Color(0xFF15101F)
                                : const Color(0xFFD6C098));

                      return GestureDetector(
                        onTap: () => _tapShadow(item),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isMatched
                                  ? (dark
                                        ? const [
                                            Color(0xFF163626),
                                            Color(0xFF11281D),
                                          ]
                                        : const [
                                            Color(0xFFECFDF5),
                                            Color(0xFFD1FAE5),
                                          ])
                                  : hovering
                                  ? (dark
                                        ? const [
                                            Color(0xFF3A2D14),
                                            Color(0xFF2B210E),
                                          ]
                                        : const [
                                            Color(0xFFFFFBEB),
                                            Color(0xFFFEF3C7),
                                          ])
                                  : (dark
                                        ? const [
                                            Color(0xFF2A2438),
                                            Color(0xFF211C2D),
                                          ]
                                        : const [
                                            Color(0xFFFFFFFF),
                                            Color(0xFFFFF8EC),
                                          ]),
                            ),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: borderColor,
                              width: isMatched || hovering || isWrong ? 3 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: lipColor,
                                blurRadius: 0,
                                offset: const Offset(0, 5),
                              ),
                              BoxShadow(
                                color: dark
                                    ? const Color(0x40000000)
                                    : const Color(0x162A1E3C),
                                blurRadius: 14,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Spotlight halo behind silhouette
                              if (!isMatched)
                                Container(
                                  width: 84,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        (hovering
                                                ? const Color(0xFFF59E0B)
                                                : const Color(0xFFE68A1E))
                                            .withValues(
                                              alpha: dark ? 0.22 : 0.16,
                                            ),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  isMatched
                                      ? FloatingMotion(
                                          distance: 4,
                                          child: EmojiIcon(
                                            item.emoji,
                                            size: 62,
                                          ),
                                        )
                                      : ColorFiltered(
                                          colorFilter: ColorFilter.mode(
                                            dark
                                                ? const Color(0xFF7B6F99)
                                                : const Color(0xFF2B2440),
                                            BlendMode.srcIn,
                                          ),
                                          child: Opacity(
                                            opacity: dark ? 0.78 : 0.82,
                                            child: EmojiIcon(
                                              item.emoji,
                                              size: 62,
                                            ),
                                          ),
                                        ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMatched
                                          ? const Color(
                                              0xFF22C55E,
                                            ).withValues(alpha: 0.16)
                                          : (dark
                                                ? Colors.white.withValues(
                                                    alpha: 0.06,
                                                  )
                                                : const Color(0xFFF3EAD8)),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      isMatched
                                          ? '${ar ? item.ar : item.en} ✓'
                                          : '؟',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: isMatched
                                            ? (dark
                                                  ? const Color(0xFF7BE0A8)
                                                  : const Color(0xFF15803D))
                                            : mutedInkOf(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Draggable & Tappable Character Tray or Next Round Button
            if (done)
              GlowButton(
                label: copy.t('الجولة الجاية! 🎉', 'Next round! 🎉'),
                height: 60,
                colors: const [Color(0xFFF59E0B), Color(0xFFE66D24)],
                foreground: Colors.white,
                onTap: () => setState(() => _loadRound(_round + 1)),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: cardColorOf(context).withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: dark
                        ? hairlineOf(context)
                        : const Color(0xFFEADCC2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0x45000000)
                          : const Color(0x18000000),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final item in _choices)
                      if (!_matched.contains(item.id))
                        Draggable<String>(
                          data: item.id,
                          onDragStarted: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedId = item.id);
                          },
                          feedback: Material(
                            type: MaterialType.transparency,
                            child: Transform.scale(
                              scale: 1.24,
                              child: EmojiIcon(item.emoji, size: 60),
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: 0.25,
                            child: EmojiIcon(item.emoji, size: 52),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedId =
                                    _selectedId == item.id ? null : item.id,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: _selectedId == item.id
                                      ? const [
                                          Color(0xFFFFE599),
                                          Color(0xFFFFC145),
                                        ]
                                      : (dark
                                            ? const [
                                                Color(0xFF332B47),
                                                Color(0xFF272038),
                                              ]
                                            : const [
                                                Color(0xFFFFFBF2),
                                                Color(0xFFFFF0D4),
                                              ]),
                                ),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: _selectedId == item.id
                                      ? const Color(0xFFD97706)
                                      : (dark
                                            ? const Color(0xFF4D4269)
                                            : const Color(0xFFE6CFA0)),
                                  width: _selectedId == item.id ? 3 : 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _selectedId == item.id
                                        ? const Color(0xFFB45309)
                                        : (dark
                                              ? const Color(0xFF15101F)
                                              : const Color(0xFFD4B886)),
                                    blurRadius: 0,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: EmojiIcon(item.emoji, size: 42),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
