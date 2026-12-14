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
    final dark = isDarkOf(context);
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
          // Curved Atmospheric Command Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 8,
                18,
                22,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.26),
                            const Color(0xFF1D1829),
                          ),
                          const Color(0xFF161320),
                        ]
                      : [
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.16),
                            const Color(0xFFFFFAF6),
                          ),
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.05),
                            pageBgOf(context),
                          ),
                        ],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(34),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: brand.withValues(alpha: dark ? 0.22 : 0.12),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar
                  Row(
                    children: [
                      _RoundIconButton(
                        icon: AppIcons.back,
                        label: copy.back,
                        onTap: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cardColorOf(context).withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: hairlineOf(context)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EmojiIcon(now.hour < 12 ? '☀️' : '🌙', size: 15),
                            const SizedBox(width: 6),
                            Text(
                              '${weekdayNames(copy)[now.weekday]} ${shortDate(now)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: inkOf(context),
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
                  const SizedBox(height: 14),

                  // Mom Profile Row
                  EntranceAnimation(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: brand,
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
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.6,
                                          color: inkOf(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const EmojiIcon('👋', size: 26),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Hero(
                            tag: avatarHeroTag(ProfileId.mom),
                            child: Container(
                              padding: const EdgeInsets.all(3.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: brandGradientOf(context),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: brand.withValues(alpha: 0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: AvatarView(
                                profile: mom,
                                size: 60,
                                color: brand,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Quick Action Command Dock
                  EntranceAnimation(
                    index: 1,
                    child: Row(
                      children: [
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '🤖',
                            label: copy.t('المساعد', 'AI Chat'),
                            accent: const Color(0xFF7B68EE),
                            badge: 'AI',
                            onTap: () => open(const AssistantScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '📝',
                            label: copy.t('ملاحظات', 'Notes'),
                            accent: const Color(0xFFD98B00),
                            badge: openNotes > 0 ? '$openNotes' : null,
                            onTap: () => open(const NotesScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: '🛒',
                            label: copy.t('المشتريات', 'Shop'),
                            accent: const Color(0xFFE06A4A),
                            onTap: () => open(const ShoppingListScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickDockButton(
                            emoji: dosesLeft > 0 ? '💊' : '🩺',
                            label: copy.t('الصحة', 'Health'),
                            accent: const Color(0xFF2AA86B),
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
    required this.accent,
    required this.onTap,
    this.badge,
  });

  final String emoji;
  final String label;
  final Color accent;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: cardColorOf(context).withValues(alpha: dark ? 0.85 : 0.96),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.28 : 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: dark ? 0.18 : 0.10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: EmojiIcon(emoji, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
              ],
            ),
            if (badge != null)
              PositionedDirectional(
                top: -4,
                end: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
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
    final accent = const Color(0xFF7B68EE);
    final left = (total - done).clamp(0, 999);
    final progress = total == 0 ? 0.0 : done / total;

    return Pressable(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [
                    Color.alphaBlend(
                      accent.withValues(alpha: 0.22),
                      const Color(0xFF1D1A2B),
                    ),
                    const Color(0xFF161321),
                  ]
                : [
                    Colors.white,
                    Color.alphaBlend(
                      accent.withValues(alpha: 0.09),
                      Colors.white,
                    ),
                  ],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.34 : 0.22),
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: dark ? 0.16 : 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: EmojiIcon(nextTaskEmoji, size: 24),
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
                          fontWeight: FontWeight.w900,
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
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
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
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B68EE), Color(0xFFEC4899)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          copy.t('اقتراح AI', 'AI Ideas'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: accent.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
