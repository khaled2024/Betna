import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../assistant/ui/assistant_screen.dart';
import '../../health/logic/health_provider.dart';
import '../../kids/logic/kids_providers.dart';
import '../../kids/logic/stars_provider.dart';
import '../../kids/ui/parent_panel_screen.dart';
import '../../kids/ui/pin_dialog.dart';
import '../../kids/ui/stars_screen.dart';
import '../../kids/ui/video_search_screen.dart';
import '../../meals/logic/meals_providers.dart';
import '../../meals/ui/recipe_screen.dart';
import '../../meals/ui/shopping_list_screen.dart';
import '../../meals/ui/week_plan_screen.dart';
import '../../notes/logic/notes_provider.dart';
import '../../notes/ui/notes_screen.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../profiles/ui/avatar_picker_sheet.dart';
import '../../profiles/ui/avatar_view.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/settings_nav.dart';
import '../tasks/home_tasks_provider.dart';
import '../tasks/mom_tasks_screen.dart';
import 'mom_shell.dart';

part 'mom_sections.dart';

class MomHomeScreen extends ConsumerWidget {
  const MomHomeScreen({super.key, this.embedded = false});

  /// When true, lives inside [MomShell] tabs (no duplicate page chrome).
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mom = ref.watch(profilesProvider.select((p) => p[ProfileId.mom]!));
    final kids = ref.watch(kidProfilesProvider);
    final meals = ref.watch(mealsProvider);
    final keysReady = ref.watch(
      apiKeysProvider.select((k) => k.hasYoutube && k.hasGroq),
    );
    final copy = ref.watch(appCopyProvider);
    final brand = brandOf(context);
    final now = DateTime.now();
    final weekStart = weekStartOf(now);
    final weekKey = dateKey(weekStart);
    final thisWeek = ref.watch(
      weekPlansProvider.select((w) => w[weekKey] ?? const <int, String>{}),
    );
    final byId = {for (final m in meals) m.id: m};
    final todayMeal = byId[thisWeek[now.weekday]];
    final lunchDays = {...ref.watch(mealDaysProvider), ...thisWeek.keys};
    final nextDay = weekdayOrder
        .where(
          (d) =>
              dateForWeekday(weekStart, d).isAfter(dateOnly(now)) &&
              byId[thisWeek[d]] != null,
        )
        .firstOrNull;
    final dosesLeft = ref.watch(
      healthProvider.select((h) => h.dosesLeftToday()),
    );
    final openNotes = ref.watch(
      notesProvider.select((list) => list.where((n) => !n.done).length),
    );
    final homeTasks = ref.watch(homeTasksProvider);
    final openTasks = homeTasks.where((t) => !t.done).toList();
    final doneTasksCount = homeTasks.length - openTasks.length;
    // Rebuild kid corner cards only when visible counts change.
    ref.watch(starsProvider.select((s) => s.todayStars.length));
    ref.watch(watchUsageProvider);
    ref.watch(kidVideosProvider.select((v) => v.length));
    final greeting = copy.greetingNow();

    void open(Widget screen) =>
        Navigator.push(context, CupertinoPageRoute(builder: (_) => screen));

    Future<void> openKids(Widget screen) async {
      if (await requestParentPin(context, ref) && context.mounted) open(screen);
    }

    void goTab(int i) {
      final shell = MomShell.of(context);
      if (shell != null) {
        shell.goTab(i);
      }
    }

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // Borderless Editorial Daily Brief Header (Maple / Apple Journal style)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 8,
                18,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Minimal Top Bar
                  Row(
                    children: [
                      _RoundIconButton(
                        icon: AppIcons.back,
                        label: copy.back,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cardColorOf(context),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: hairlineOf(context)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EmojiIcon(now.hour < 12 ? '☀️' : '🌙', size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${weekdayNames(copy)[now.weekday]} ${shortDate(now)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: mutedInkOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      _RoundIconButton(
                        icon: keysReady ? AppIcons.settings : AppIcons.warning,
                        color: keysReady ? inkOf(context) : warningColor,
                        onTap: () => openAppSettings(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Mom Profile Row on open canvas
                  EntranceAnimation(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: mutedInkOf(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        mom.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                          color: inkOf(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const EmojiIcon('👋', size: 22),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Hero(
                            tag: avatarHeroTag(ProfileId.mom),
                            child: Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: brand.withValues(alpha: 0.28),
                                  width: 1.5,
                                ),
                              ),
                              child: AvatarView(
                                profile: mom,
                                size: 54,
                                color: brand,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Direction B Tactile Pastel Quick Action Tiles (4-up row)
                  EntranceAnimation(
                    index: 1,
                    child: Row(
                      children: [
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '✨',
                            label: copy.t('المساعد', 'AI Chat'),
                            pastel: Pastel.butter,
                            badge: 'AI',
                            onTap: () => open(const AssistantScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '📝',
                            label: copy.t('ملاحظات', 'Notes'),
                            pastel: Pastel.sky,
                            badge: openNotes > 0 ? '$openNotes' : null,
                            onTap: () => open(const NotesScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '🛒',
                            label: copy.t('المشتريات', 'Shop'),
                            pastel: Pastel.blush,
                            onTap: () => open(const ShoppingListScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: dosesLeft > 0 ? '💊' : '🩺',
                            label: copy.t('الصحة', 'Health'),
                            pastel: Pastel.mint,
                            badge: dosesLeft > 0 ? '$dosesLeft' : null,
                            onTap: () => goTab(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (!keysReady)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: BentoCard(
                  pastel: Pastel.butter,
                  emoji: '🔑',
                  title: copy.finishSetup,
                  subtitle: copy.finishSetupSub,
                  height: 104,
                  emojiSize: 54,
                  onTap: () => openAppSettings(context),
                ),
              ),
            ),

          // Smart Mom Home Tasks Live Card
          _SectionTitle(copy.t('مهام البيت الذكية', 'Smart Home Tasks')),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 2,
                child: _MomTasksHomeCard(
                  total: homeTasks.length,
                  done: doneTasksCount,
                  nextTaskTitle: openTasks.isEmpty ? null : openTasks.first.title,
                  nextTaskEmoji: openTasks.isEmpty ? '✨' : openTasks.first.emoji,
                  copy: copy,
                  onOpen: () => open(const MomTasksScreen()),
                  onOpenAi: () =>
                      open(const MomTasksScreen(openAiOnStart: true)),
                ),
              ),
            ),
          ),

          // Today's Meal + Week Strip Section
          _SectionTitle(copy.t('مطبخ النهاردة', 'Today in the kitchen')),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 2,
                child: _TodayCard(
                  copy: copy,
                  mealName: todayMeal?.name,
                  emoji: todayMeal?.emoji ?? '',
                  ingredients: todayMeal?.ingredients.length ?? 0,
                  nextLabel: nextDay == null
                      ? null
                      : '${weekdayNames(copy)[nextDay]}: ${byId[thisWeek[nextDay]]!.name}',
                  onTap: todayMeal == null
                      ? () => open(const WeekPlanScreen())
                      : () => openMealRecipe(context, todayMeal),
                  onShopping: () => open(const ShoppingListScreen()),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 3,
                child: WeekStrip(
                  weekStart: weekStart,
                  lunchDays: lunchDays,
                  emojis: {
                    for (final MapEntry(:key, :value) in thisWeek.entries)
                      if (byId[value]?.emoji.isNotEmpty ?? false)
                        key: byId[value]!.emoji,
                  },
                  onTapDay: (_) => open(const WeekPlanScreen()),
                ),
              ),
            ),
          ),

          // Kids Corner Section
          _SectionTitle(
            copy.t('ركن الأطفال', 'Kids corner'),
            icon: AppIcons.lock,
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 4,
                child: Column(
                  children: [
                    for (var i = 0; i < kids.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _KidCorner(
                        copy: copy,
                        kid: kids[i],
                        stars: todayStarsCountForChild(i),
                        videos: videoCountForChild(i),
                        watchedMinutes: watchMinutesTodayForChild(i),
                        onVideos: () async {
                          await ref
                              .read(profilesProvider.notifier)
                              .setActiveChild(i);
                          if (!context.mounted) return;
                          await openKids(const ParentPanelScreen());
                        },
                        onStars: () async {
                          await ref
                              .read(profilesProvider.notifier)
                              .setActiveChild(i);
                          if (!context.mounted) return;
                          await openKids(const StarsScreen());
                        },
                        onSearch: () async {
                          await ref
                              .read(profilesProvider.notifier)
                              .setActiveChild(i);
                          if (!context.mounted) return;
                          await openKids(const VideoSearchScreen());
                        },
                      ),
                    ],
                    if (kids.length < maxKidProfiles) ...[
                      const SizedBox(height: 12),
                      Pressable(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          showAddChildSheet(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: cardColorOf(context),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: brand.withValues(alpha: 0.28),
                              width: 1.4,
                            ),
                            boxShadow: softShadowOf(context),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: brand.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  color: brand,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                copy.t('إضافة طفل جديد', 'Add new child'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: brand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: (embedded ? 112 : 36) + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickDockButton extends StatelessWidget {
  const _QuickDockButton({
    required this.emoji,
    required this.label,
    required this.pastel,
    required this.onTap,
    this.badge,
  });

  final String emoji;
  final String label;
  final Pastel pastel;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final tone = pastel.resolve(context);
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: tactileDecoration(
          fill: tone.fill,
          border: tone.borderOf(dark: dark),
          rim: tone.rimOf(dark: dark),
          radius: 18,
          borderWidth: 1.5,
          rimHeight: 3.5,
          dark: dark,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EmojiIcon(emoji, size: 24),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: inkOf(context),
                  ),
                ),
              ],
            ),
            if (badge != null)
              PositionedDirectional(
                top: -6,
                end: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: cardColorOf(context),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: tone.borderOf(dark: dark),
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      color: tone.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MomTasksHomeCard extends StatelessWidget {
  const _MomTasksHomeCard({
    required this.total,
    required this.done,
    required this.nextTaskTitle,
    required this.nextTaskEmoji,
    required this.copy,
    required this.onOpen,
    required this.onOpenAi,
  });

  final int total;
  final int done;
  final String? nextTaskTitle;
  final String nextTaskEmoji;
  final AppCopy copy;
  final VoidCallback onOpen;
  final VoidCallback onOpenAi;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final tone = Pastel.mint.resolve(context);
    final left = (total - done).clamp(0, 999);
    final progress = total == 0 ? 0.0 : done / total;

    return Pressable(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: tactileDecoration(
          fill: tone.fill,
          border: tone.borderOf(dark: dark),
          rim: tone.rimOf(dark: dark),
          radius: 20,
          borderWidth: 1.5,
          rimHeight: 3.5,
          dark: dark,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cardColorOf(context).withValues(alpha: dark ? 0.45 : 0.88),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: tone.borderOf(dark: dark),
                      width: 1.2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: EmojiIcon(nextTaskEmoji, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        left == 0
                            ? copy.t(
                                'كل مهام البيت خلصت النهاردة! 🎉',
                                'All home tasks done today! 🎉',
                              )
                            : copy.t(
                                'متبقي $left مهام في البيت',
                                '$left home tasks left today',
                              ),
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nextTaskTitle != null
                            ? copy.t('الجاية: $nextTaskTitle', 'Next: $nextTaskTitle')
                            : copy.t(
                                'اضغطي لإضافة مهام أو خطة ذكية',
                                'Tap to add tasks or ask AI',
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: tone.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Pressable(
                  onTap: onOpenAi,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: tactileDecoration(
                      fill: cardColorOf(context),
                      border: tone.borderOf(dark: dark),
                      rim: tone.rimOf(dark: dark),
                      radius: 12,
                      borderWidth: 1.2,
                      rimHeight: 2,
                      dark: dark,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: tone.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          copy.t('اقتراح AI', 'AI Ideas'),
                          style: TextStyle(
                            color: tone.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: cardColorOf(context).withValues(alpha: dark ? 0.35 : 0.72),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: tone.borderOf(dark: dark),
                  width: 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: tone.accent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
