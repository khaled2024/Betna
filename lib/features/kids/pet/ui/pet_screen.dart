import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_popups.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../duas/ui/duas_screen.dart';
import '../../wudu/ui/wudu_screen.dart';
import '../../games/ui/game_toast.dart';
import '../../games/ui/kids_play_frame.dart';
import '../../games/ui/soft_game_route.dart';
import '../../morning/ui/morning_routine_screen.dart';
import '../data/pet_models.dart';
import '../logic/pet_provider.dart';

Route<void> petScreenRoute() => softGameRoute(builder: (_) => const PetScreen());

/// Interactive virtual pet room that grows as the child completes routines,
/// stories, stars, and games.
class PetScreen extends ConsumerStatefulWidget {
  const PetScreen({super.key});

  @override
  ConsumerState<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends ConsumerState<PetScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String? _bubble;
  var _heartBurst = 0;

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _triggerBounce(String message) {
    _bounce.forward(from: 0);
    setState(() {
      _bubble = message;
      _heartBurst++;
    });
  }

  Future<void> _feed() async {
    final copy = ref.read(appCopyProvider);
    final ar = copy.isArabic;
    final pet = ref.read(petProvider);
    final oldStage = pet.stage;
    final ok = await ref.read(petProvider.notifier).feed();
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.lightImpact();
      showGameToast(
        context,
        emoji: pet.species.treatEmoji(),
        message: copy.t(
          'خلّص روتين الصبح أو قصة عشان تكسب أكل لصاحبك!',
          'Finish morning routine or a story to earn treats!',
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final updated = ref.read(petProvider);
    final leveledUp = updated.stage > oldStage;
    _triggerBounce(
      leveledUp
          ? (ar
              ? 'واااو! كبرت بقيت ${updated.stageTitle(arabic: true)}! 🎉'
              : 'Whoa! I grew into ${updated.stageTitle(arabic: false)}! 🎉')
          : (ar
              ? 'يممم! شكراً يا بطل، بحبك أوي 💖'
              : 'Yum! Thank you buddy, I love you! 💖'),
    );
  }

  Future<void> _cuddle() async {
    HapticFeedback.selectionClick();
    await ref.read(petProvider.notifier).cuddle();
    if (!mounted) return;
    final ar = ref.read(appCopyProvider).isArabic;
    final kidName = ref.read(profilesProvider)[ProfileId.kid]!.name;
    final linesAr = [
      'أهلاً يا $kidName! إنت أشطر بطل النهاردة 🌟',
      'هييي! الطبطبة بتاعتك بتفرحني أوي 💛',
      'يلا نخلّص روتين الصبح سوا! ✨',
      'أنا فخور بيك يا $kidName! 💪',
    ];
    final linesEn = [
      'Hi $kidName! You are the best buddy today 🌟',
      'Hehe! That tickles, thank you 💛',
      'Let’s finish our morning routine together! ✨',
      'I’m so proud of you, $kidName! 💪',
    ];
    final pool = ar ? linesAr : linesEn;
    _triggerBounce(pool[math.Random().nextInt(pool.length)]);
  }

  Future<void> _renameDialog() async {
    final copy = ref.read(appCopyProvider);
    final pet = ref.read(petProvider);
    final saved = await showAppTextPrompt(
      context,
      title: copy.t('سمّي صاحبك', 'Name your buddy'),
      initialValue: pet.displayName(arabic: copy.isArabic),
      placeholder: pet.species.defaultName(arabic: copy.isArabic),
      cancel: copy.t('إلغاء', 'Cancel'),
      confirm: copy.t('حفظ', 'Save'),
      emoji: pet.emoji,
      textCapitalization: TextCapitalization.words,
    );
    if (!mounted) return;
    if (saved != null && saved.trim().isNotEmpty) {
      await ref.read(petProvider.notifier).rename(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final pet = ref.watch(petProvider);
    final accent = pet.species.accent();
    final wash = pet.species.wash();
    final dark = isDarkOf(context);
    final ink = inkOf(context);
    final cardBg = cardColorOf(context);

    return KidsPlayFrame(
      title: copy.t('صاحبي الأليف', 'My Buddy'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pet Habitat Stage
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? [
                          Color.lerp(const Color(0xFF231D32), accent, 0.22)!,
                          const Color(0xFF1B1726),
                        ]
                      : [wash, Colors.white],
                ),
                borderRadius: BorderRadius.circular(32),
                border: dark
                    ? Border.all(color: accent.withValues(alpha: 0.28))
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0x44000000)
                        : accent.withValues(alpha: 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _StatPill(
                        emoji: '⭐',
                        label: '${copy.t('المستوى', 'Lv')} ${pet.stage}/5',
                        color: dark
                            ? const Color(0x33F59E0B)
                            : const Color(0xFFFFF1C9),
                        ink: dark
                            ? const Color(0xFFFFD166)
                            : const Color(0xFF9C6500),
                      ),
                      const Spacer(),
                      _StatPill(
                        emoji: pet.species.treatEmoji(),
                        label: '${pet.treats}',
                        color: accent.withValues(alpha: dark ? 0.24 : 0.16),
                        ink: accent,
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        emoji: '💖',
                        label: '${pet.happiness}%',
                        color: dark
                            ? const Color(0x33EC4899)
                            : const Color(0xFFFFE0EC),
                        ink: dark
                            ? const Color(0xFFFF85B3)
                            : const Color(0xFFD63B78),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Speech bubble
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      key: ValueKey(_bubble ?? 'default-${pet.stage}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF282236) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: accent.withValues(alpha: dark ? 0.35 : 0.25),
                        ),
                      ),
                      child: Text(
                        _bubble ??
                            (pet.lastRewardReason.isNotEmpty
                                ? copy.t(
                                    'برافو! كسبت أكل من: ${pet.lastRewardReason} 🎉',
                                    'Yay! Earned a treat from: ${pet.lastRewardReason} 🎉',
                                  )
                                : copy.t(
                                    'اضغط عليّا عشان نلعب أو أكّلني! 💛',
                                    'Tap me to cuddle or feed me! 💛',
                                  )),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Interactive Pet Avatar
                  GestureDetector(
                    onTap: _cuddle,
                    child: AnimatedBuilder(
                      animation: _bounce,
                      builder: (context, child) {
                        final t = _bounce.value;
                        final scale = 1.0 + math.sin(t * math.pi) * 0.18;
                        final dy = -math.sin(t * math.pi) * 14;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(scale: scale, child: child),
                        );
                      },
                      child: FloatingMotion(
                        distance: 6,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dark
                                ? const Color(0xFF2A2438)
                                : Colors.white,
                            border: Border.all(
                              color: accent.withValues(
                                alpha: dark ? 0.55 : 0.35,
                              ),
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(
                                  alpha: dark ? 0.3 : 0.22,
                                ),
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PetGlyph(pet: pet, size: 72),
                              if (_heartBurst > 0)
                                Positioned(
                                  top: 12,
                                  right: 16,
                                  child: Text(
                                    '💖',
                                    key: ValueKey(_heartBurst),
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Pet Name + Edit
                  GestureDetector(
                    onTap: _renameDialog,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pet.displayName(arabic: ar),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.edit_rounded,
                          size: 18,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pet.stageTitle(arabic: ar),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Growth Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: pet.stageProgress,
                      minHeight: 12,
                      backgroundColor: accent.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation(accent),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pet.stage >= 5
                        ? copy.t(
                            'وصل لأكبر مرحلة! نجم لامع ✨',
                            'Max stage reached! Shining Star ✨',
                          )
                        : copy.t(
                            '${pet.xp} / ${pet.nextStageXp} نقطة للنمو الجاي',
                            '${pet.xp} / ${pet.nextStageXp} XP to grow',
                          ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: mutedInkOf(context),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: GlowButton(
                          label: copy.t(
                            'أكّله (${pet.treats})',
                            'Feed (${pet.treats})',
                          ),
                          emoji: pet.species.treatEmoji(),
                          height: 60,
                          colors: [accent, accent.withValues(alpha: 0.82)],
                          foreground: Colors.white,
                          onTap: _feed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlowButton(
                          label: copy.t('طبطب عليه', 'Cuddle'),
                          emoji: '🤗',
                          height: 60,
                          colors: const [Color(0xFFFFD166), Color(0xFFFFB74D)],
                          foreground: const Color(0xFF3E2600),
                          onTap: _cuddle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Choose Companion Species
            Text(
              copy.t('اختار صاحبك المفضّل', 'Pick your buddy'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final sp in PetSpecies.values) ...[
                  Expanded(
                    child: _SpeciesTile(
                      species: sp,
                      selected: pet.species == sp,
                      arabic: ar,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(petProvider.notifier).chooseSpecies(sp);
                      },
                    ),
                  ),
                  if (sp != PetSpecies.values.last) const SizedBox(width: 10),
                ],
              ],
            ),

            const SizedBox(height: 20),

            // How to earn treats
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: hairlineOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t(
                      'إزاي تكسب ${pet.species.treatLabel(arabic: true)}؟ ${pet.species.treatEmoji()}',
                      'How to earn ${pet.species.treatLabel(arabic: false)}? ${pet.species.treatEmoji()}',
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HabitRow(
                    emoji: '💧',
                    title: copy.t('تعلّم الوضوء بالخطوات', 'Learn Wudu step-by-step'),
                    reward: '+1 ${pet.species.treatEmoji()}',
                    onTap: () => Navigator.push(context, wuduScreenRoute()),
                  ),
                  _HabitRow(
                    emoji: '🤲',
                    title: copy.t('أذكار وأدعية يومية', 'Daily Duas'),
                    reward: '+1 ${pet.species.treatEmoji()}',
                    onTap: () => Navigator.push(context, duasScreenRoute()),
                  ),
                  _HabitRow(
                    emoji: '☀️',
                    title: copy.t('روتين الصباح', 'Morning routine'),
                    reward: '+1 ${pet.species.treatEmoji()}',
                    onTap: () => Navigator.push(
                      context,
                      softGameRoute(builder: (_) => const MorningRoutineScreen()),
                    ),
                  ),
                  _HabitRow(
                    emoji: '🕌',
                    title: copy.t('قصة من قصص الأنبياء', 'Read a Prophet story'),
                    reward: '+2 ${pet.species.treatEmoji()}',
                  ),
                  _HabitRow(
                    emoji: '📸',
                    title: copy.t('مهمة الكاميرا الاستكشافية', 'Camera Scavenger Hunt'),
                    reward: '+1 ${pet.species.treatEmoji()}',
                  ),
                  _HabitRow(
                    emoji: '⭐',
                    title: copy.t('نجمة جديدة من ماما أو بابا', 'Earn a star from Mom/Dad'),
                    reward: '+1 ${pet.species.treatEmoji()}',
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

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.emoji,
    required this.label,
    required this.color,
    required this.ink,
  });

  final String emoji;
  final String label;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 5),
          Text(
            label,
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

class _SpeciesTile extends StatelessWidget {
  const _SpeciesTile({
    required this.species,
    required this.selected,
    required this.arabic,
    required this.onTap,
  });

  final PetSpecies species;
  final bool selected;
  final bool arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = species.accent();
    final dark = isDarkOf(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? (dark
                    ? Color.lerp(const Color(0xFF221D2E), accent, 0.22)
                    : species.wash())
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : hairlineOf(context),
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(species.emojiForStage(2), style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              species.speciesLabel(arabic: arabic),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? accent : inkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.emoji,
    required this.title,
    required this.reward,
    this.onTap,
  });

  final String emoji;
  final String title;
  final String reward;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: inkOf(context),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: dark ? const Color(0x33F59E0B) : const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                reward,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: dark
                      ? const Color(0xFFFFD166)
                      : const Color(0xFF8C5A00),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders the pet as one emoji glyph (never wraps) and, at the top stage,
/// a small crown tilted on its head instead of a second emoji in the text.
class PetGlyph extends StatelessWidget {
  const PetGlyph({super.key, required this.pet, required this.size});

  final PetState pet;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glyph = Text(
      pet.emoji,
      maxLines: 1,
      softWrap: false,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: size, height: 1.0),
    );
    if (!pet.crowned) return glyph;
    return SizedBox(
      width: size * 1.25,
      height: size * 1.3,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          glyph,
          Positioned(
            top: -size * 0.08,
            child: Transform.rotate(
              angle: -0.22,
              child: Text(
                '👑',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontSize: size * 0.48, height: 1.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
