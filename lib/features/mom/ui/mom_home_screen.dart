import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/dates.dart';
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
import '../../profiles/ui/avatar_view.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/settings_nav.dart';
import 'mom_shell.dart';

part 'mom_sections.dart';

class MomHomeScreen extends ConsumerWidget {
  const MomHomeScreen({super.key, this.embedded = false});

  /// When true, lives inside [MomShell] tabs (no duplicate page chrome).
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    final mom = profiles[ProfileId.mom]!;
    final kid = profiles[ProfileId.kid]!;
    final meals = ref.watch(mealsProvider);
    final keys = ref.watch(apiKeysProvider);
    final copy = ref.watch(appCopyProvider);
    final brand = brandOf(context);
    final now = DateTime.now();
    final thisWeek = ref.watch(weekPlansProvider)[dateKey(weekStartOf(now))] ?? const {};
    final byId = {for (final m in meals) m.id: m};
    final todayMeal = byId[thisWeek[now.weekday]];
    final lunchDays = {...ref.watch(mealDaysProvider), ...thisWeek.keys};
    final weekStart = weekStartOf(now);
    final nextDay = weekdayOrder
        .where((d) => dateForWeekday(weekStart, d).isAfter(dateOnly(now)) && byId[thisWeek[d]] != null)
        .firstOrNull;
    final keysReady = keys.hasYoutube && keys.hasGroq;
    final health = ref.watch(healthProvider);
    final dosesLeft = health.dosesLeftToday();
    final nextAppointment = health.nextAppointment;
    final openNotes = ref.watch(notesProvider).where((n) => !n.done).length;
    final todayStars = ref.watch(starsProvider).todayStars.length;
    ref.watch(watchUsageProvider);
    final watchedMinutes = ref.read(watchUsageProvider.notifier).todaySeconds ~/ 60;
    final greeting = copy.greetingNow();

    void open(Widget screen) => Navigator.push(context, CupertinoPageRoute(builder: (_) => screen));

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
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    _RoundIconButton(
                      icon: AppIcons.back,
                      label: copy.back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    _RoundIconButton(
                      icon: keysReady ? AppIcons.settings : AppIcons.warning,
                      color: keysReady ? inkOf(context) : warningColor,
                      onTap: () => openAppSettings(context),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(greeting, style: TextStyle(fontSize: 15, color: mutedInkOf(context))),
                                const SizedBox(width: 6),
                                EmojiIcon(now.hour < 12 ? '☀️' : '🌙', size: 16),
                              ],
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
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      color: inkOf(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const EmojiIcon('👋', size: 28),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: cardColorOf(context),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: hairlineOf(context)),
                              ),
                              child: Text(
                                '${weekdayNames(copy)[now.weekday]} ${shortDate(now)}',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: inkOf(context)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Hero(
                        tag: avatarHeroTag(ProfileId.mom),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: momGradient),
                          ),
                          child: AvatarView(profile: mom, size: 64, color: brand),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 1,
                  child: _TodayStrip(
                    copy: copy,
                    mealLabel: todayMeal == null
                        ? copy.noLunchPlanned
                        : '${todayMeal.emoji.isNotEmpty ? '${todayMeal.emoji} ' : ''}${todayMeal.name}',
                    dosesLeft: dosesLeft,
                    openNotes: openNotes,
                    onMeal: () => goTab(1),
                    onHealth: () => goTab(2),
                    onNotes: () => open(const NotesScreen()),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 2,
                  child: WeekStrip(
                    weekStart: weekStart,
                    lunchDays: lunchDays,
                    emojis: {
                      for (final MapEntry(:key, :value) in thisWeek.entries)
                        if (byId[value]?.emoji.isNotEmpty ?? false) key: byId[value]!.emoji,
                    },
                    onTapDay: (_) => open(const WeekPlanScreen()),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 3,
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
            if (!keysReady)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: BentoCard(
                    pastel: Pastel.butter,
                    emoji: '🔑',
                    title: copy.finishSetup,
                    subtitle: copy.finishSetupSub,
                    height: 108,
                    emojiSize: 58,
                    onTap: () => openAppSettings(context),
                  ),
                ),
              ),
            _SectionTitle(copy.quickSection),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 4,
                  child: Row(
                    children: [
                      Expanded(
                        child: BentoCard(
                          pastel: Pastel.lilac,
                          emoji: '🤖',
                          title: copy.parentAssistantTitle,
                          subtitle: copy.assistantSubtitle,
                          badge: 'AI',
                          height: 132,
                          emojiSize: 48,
                          onTap: () => open(const AssistantScreen()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BentoCard(
                          pastel: Pastel.sky,
                          emoji: dosesLeft > 0 ? '💊' : '🩺',
                          title: copy.healthTitle(kid.name),
                          subtitle: dosesLeft > 0
                              ? copy.dosesLeftLabel(dosesLeft)
                              : nextAppointment != null
                              ? copy.doctorOn(shortDate(nextAppointment.at))
                              : copy.healthFromTab,
                          badge: dosesLeft > 0 ? '$dosesLeft' : null,
                          height: 132,
                          emojiSize: 48,
                          onTap: () => goTab(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 5,
                  child: BentoCard(
                    pastel: Pastel.butter,
                    emoji: '📝',
                    title: copy.homeNotes,
                    subtitle: openNotes > 0 ? copy.notesWaiting(openNotes) : copy.notesVoiceHint,
                    badge: openNotes > 0 ? '$openNotes' : null,
                    height: 100,
                    emojiSize: 48,
                    onTap: () => open(const NotesScreen()),
                  ),
                ),
              ),
            ),
            _SectionTitle(copy.kidCornerTitle(kid.name), icon: AppIcons.lock),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: EntranceAnimation(
                  index: 6,
                  child: _KidCorner(
                    copy: copy,
                    kid: kid,
                    stars: todayStars,
                    videos: ref.watch(kidVideosProvider).length,
                    watchedMinutes: watchedMinutes,
                    onVideos: () => openKids(const ParentPanelScreen()),
                    onStars: () => openKids(const StarsScreen()),
                    onSearch: () => openKids(const VideoSearchScreen()),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: (embedded ? 100 : 32) + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }
}

class _TodayStrip extends StatelessWidget {
  const _TodayStrip({
    required this.copy,
    required this.mealLabel,
    required this.dosesLeft,
    required this.openNotes,
    required this.onMeal,
    required this.onHealth,
    required this.onNotes,
  });

  final AppCopy copy;
  final String mealLabel;
  final int dosesLeft;
  final int openNotes;
  final VoidCallback onMeal;
  final VoidCallback onHealth;
  final VoidCallback onNotes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          Expanded(child: _TodayChip(emoji: '🍽️', label: mealLabel, onTap: onMeal)),
          const SizedBox(width: 8),
          Expanded(
            child: _TodayChip(
              emoji: '💊',
              label: dosesLeft > 0 ? copy.dosesLeftLabel(dosesLeft) : copy.medsOk,
              alert: dosesLeft > 0,
              onTap: onHealth,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TodayChip(
              emoji: '📝',
              label: copy.notesCountLabel(openNotes),
              onTap: onNotes,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayChip extends StatelessWidget {
  const _TodayChip({
    required this.emoji,
    required this.label,
    required this.onTap,
    this.alert = false,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: alert ? warningColor.withValues(alpha: 0.1) : chipColorOf(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            EmojiIcon(emoji, size: 18),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: alert ? warningColor : inkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
