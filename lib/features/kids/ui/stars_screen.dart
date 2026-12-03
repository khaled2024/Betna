import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/motion.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/stars_provider.dart';

const _starColor = Color(0xFFFFB800);
const _minuteOptions = [2, 5, 10, 15, 20];

/// Parent screen for rewarding good behavior with extra video minutes.
class StarsScreen extends ConsumerStatefulWidget {
  const StarsScreen({super.key});

  @override
  ConsumerState<StarsScreen> createState() => _StarsScreenState();
}

class _StarsScreenState extends ConsumerState<StarsScreen> {
  String? _justGiven;

  StarsNotifier get _stars => ref.read(starsProvider.notifier);

  Future<void> _give(StarBehavior b) async {
    HapticFeedback.heavyImpact();
    await _stars.give(b.label);
    setState(() => _justGiven = b.label);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _justGiven == b.label) setState(() => _justGiven = null);
    });
  }

  Future<void> _pickMinutes() async {
    final copy = ref.read(appCopyProvider);
    final minutes = await showIosActionSheet<int>(
      context,
      title: copy.t('كل نجمة تزوّد كام دقيقة؟', 'How many minutes per star?'),
      actions: [
        for (final m in _minuteOptions)
          IosAction(copy.t('$m دقايق', m == 1 ? '1 minute' : '$m minutes'), m),
      ],
    );
    if (minutes != null) await _stars.setMinutesPerStar(minutes);
  }

  Future<void> _addBehavior() async {
    final copy = ref.read(appCopyProvider);
    final label = TextEditingController();
    final emoji = TextEditingController(text: '⭐');
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(copy.t('سبب جديد للنجمة', 'New star reason')),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            children: [
              CupertinoTextField(
                controller: label,
                autofocus: true,
                placeholder: copy.g(
                  'مثلًا: لبست لوحدها',
                  'مثلًا: لبس لوحده',
                  'e.g. got dressed alone',
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: emoji,
                placeholder: copy.t('إيموجي', 'Emoji'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(copy.cancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(copy.add),
          ),
        ],
      ),
    );
    final text = label.text.trim();
    if (ok == true && text.isNotEmpty) {
      await _stars.addBehavior(
        StarBehavior(emoji.text.trim().isEmpty ? '⭐' : emoji.text.trim(), text),
      );
    }
    label.dispose();
    emoji.dispose();
  }

  Future<void> _removeBehavior(StarBehavior b) async {
    HapticFeedback.mediumImpact();
    final copy = ref.read(appCopyProvider);
    final ok = await showIosConfirm(
      context,
      title: copy.g(
        'تشيلي "${b.label}"؟',
        'تشيل "${b.label}"؟',
        'Remove "${b.label}"?',
      ),
      confirm: copy.g('شيل', 'شيل', 'Remove'),
      destructive: true,
    );
    if (ok) await _stars.removeBehavior(b);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(starsProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final copy = ref.watch(appCopyProvider);
    final today = state.todayStars;
    final emojiFor = {for (final b in state.behaviors) b.label: b.emoji};

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeader(
              title: copy.starsTitle(kid.name),
              emoji: '⭐',
              pastel: Pastel.butter,
              subtitle: copy.t(
                'كل نجمة = ${state.minutesPerStar} دقايق فيديو زيادة النهارده',
                'Each star = ${state.minutesPerStar} extra video minutes today',
              ),
              trailing: CircleIconButton(
                label: copy.t('وقت الفرجة', 'Watch time'),
                icon: AppIcons.timer,
                color: brandOf(context),
                onTap: _pickMinutes,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: _TodayStars(
                count: today.length,
                bonus: state.bonusMinutes,
                total: state.total,
                copy: copy,
                onUndo: today.isEmpty
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        _stars.undo();
                      },
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      copy.g(
                        'اديها نجمة على...',
                        'اديه نجمة على...',
                        'Give a star for...',
                      ),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: _addBehavior,
                    child: Icon(
                      AppIcons.addCircle,
                      color: brandOf(context),
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                for (final (i, b) in state.behaviors.indexed)
                  EntranceAnimation(
                    key: ValueKey(b.label),
                    index: i.clamp(0, 8),
                    child: _BehaviorTile(
                      behavior: b,
                      count: today.where((t) => t == b.label).length,
                      celebrating: _justGiven == b.label,
                      onTap: () => _give(b),
                      onLongPress: () => _removeBehavior(b),
                    ),
                  ),
              ],
            ),
          ),
          if (today.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Text(
                  copy.tabToday,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: Container(
                  decoration: cardDecorationOf(context),
                  child: Column(
                    children: [
                      for (final (i, label) in today.indexed.toList().reversed)
                        CupertinoListTile(
                          leading: EmojiIcon(emojiFor[label] ?? '⭐', size: 26),
                          title: Text(label),
                          additionalInfo: Text(
                            copy.t('نجمة ${i + 1}', 'Star ${i + 1}'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                copy.g(
                  'دوسي مطوّل على أي سبب عشان تشيليه. النجوم بتتصفر كل يوم والإجمالي بيفضل محفوظ.',
                  'دوس مطوّل على أي سبب عشان تشيله. النجوم بتتصفر كل يوم والإجمالي بيفضل محفوظ.',
                  'Long-press a reason to remove it. Stars reset daily; the total stays saved.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedInkOf(context),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 40 + MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }
}

class _TodayStars extends StatelessWidget {
  const _TodayStars({
    required this.count,
    required this.bonus,
    required this.total,
    required this.copy,
    required this.onUndo,
  });

  final int count;
  final int bonus;
  final int total;
  final AppCopy copy;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _starColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(cardRadius + 6),
        border: Border.all(color: _starColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: count == 0
                ? const Center(child: EmojiIcon('🌟', size: 40))
                : ListView(
                    scrollDirection: Axis.horizontal,
                    shrinkWrap: true,
                    children: [
                      for (var i = 0; i < count; i++)
                        TweenAnimationBuilder<double>(
                          key: ValueKey(i),
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.elasticOut,
                          builder: (_, v, child) =>
                              Transform.scale(scale: v, child: child),
                          child: Icon(
                            AppIcons.star,
                            color: _starColor,
                            size: 40,
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            count == 0
                ? copy.t('لسه مفيش نجوم النهارده', 'No stars yet today')
                : copy.t(
                    '$count نجمة النهارده',
                    count == 1 ? '1 star today' : '$count stars today',
                  ),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            count == 0
                ? copy.t(
                    'كل حاجة حلوة تعملها تستاهل نجمة',
                    'Every good thing deserves a star',
                  )
                : copy.t(
                    '+$bonus دقيقة فيديو زيادة',
                    '+$bonus extra video minutes',
                  ),
            style: TextStyle(fontSize: 15, color: mutedInkOf(context)),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                copy.t('إجمالي النجوم: $total', 'Total stars: $total'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: inkOf(context),
                ),
              ),
              if (onUndo != null) ...[
                const SizedBox(width: 12),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(minTapSize, minTapSize),
                  onPressed: onUndo,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.undo, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        copy.g(
                          'شيلي آخر نجمة',
                          'شيل آخر نجمة',
                          'Undo last star',
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BehaviorTile extends StatelessWidget {
  const _BehaviorTile({
    required this.behavior,
    required this.count,
    required this.celebrating,
    required this.onTap,
    required this.onLongPress,
  });

  final StarBehavior behavior;
  final int count;
  final bool celebrating;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: celebrating
                ? _starColor.withValues(alpha: 0.18)
                : cardColorOf(context),
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(
              color: celebrating ? _starColor : hairlineOf(context),
              width: celebrating ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedScale(
                    scale: celebrating ? 1.25 : 1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: EmojiIcon(behavior.emoji, size: 32),
                  ),
                  const Spacer(),
                  Text(
                    behavior.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: inkOf(context),
                    ),
                  ),
                ],
              ),
              if (count > 0)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _starColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.star,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
