import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/spotlight_tour.dart';
import '../../health/ui/health_screen.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../stories/ui/stories_screen.dart';
import 'kitchen_hub_screen.dart';
import 'mom_home_screen.dart';

/// Mom area with a floating frosted-glass bottom tab bar.
class MomShell extends ConsumerStatefulWidget {
  const MomShell({super.key, this.initialTab = 0});

  final int initialTab;

  static MomShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<MomShellState>();

  @override
  ConsumerState<MomShell> createState() => MomShellState();
}

class MomShellState extends ConsumerState<MomShell> {
  late var _tab = widget.initialTab.clamp(0, 3);
  late final Set<int> _builtTabs = {_tab};
  final List<GlobalKey> _tabKeys = List.generate(4, (_) => GlobalKey());
  bool _tourQueued = false;

  @override
  void initState() {
    super.initState();
    _maybeScheduleTour();
  }

  void _maybeScheduleTour() {
    if (_tourQueued || !Storage.isReady) return;
    if (Storage.read(StorageKeys.spotlightMomDone) == true) return;
    _tourQueued = true;
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      final ar = ref.read(appCopyProvider).isArabic;
      showSpotlightTour(
        context,
        arabic: ar,
        accent: brandOf(context),
        steps: [
          SpotlightStep(
            targetKey: _tabKeys[0],
            emoji: '🏠',
            title: ar ? 'النهارده' : 'Today',
            body: ar
                ? 'ملخص يومك بالكامل: ركن الأطفال السريع، جدول الأكل، وعلبة السناك.'
                : 'Your daily overview: quick Kids Corner access, today’s meals, and lunchbox.',
            radius: 20,
          ),
          SpotlightStep(
            targetKey: _tabKeys[1],
            emoji: '🍽️',
            title: ar ? 'المطبخ' : 'Kitchen',
            body: ar
                ? 'خطّطي وجبات الأسبوع، قائمة المشتريات، المخزون، وعلبة اللانش بوكس التفاعلية.'
                : 'Plan weekly meals, shopping lists, pantry items, and the interactive bento lunchbox.',
            radius: 20,
          ),
          SpotlightStep(
            targetKey: _tabKeys[2],
            emoji: '💊',
            title: ar ? 'الصحة' : 'Health',
            body: ar
                ? 'تابعي مواعيد الأدوية، التطعيمات، والتنبيهات الصحية لكل أفراد الأسرة.'
                : 'Track medicine schedules, reminders, and health records for the whole family.',
            radius: 20,
          ),
          SpotlightStep(
            targetKey: _tabKeys[3],
            emoji: '📖',
            title: ar ? 'حواديت' : 'Stories',
            body: ar
                ? 'حواديت قبل النوم بالصوت المصري الدافي، قصص الأنبياء، واستوديو التلوين.'
                : 'Bedtime stories with warm narration, prophet stories, and the coloring studio.',
            radius: 20,
          ),
        ],
        onDone: () {
          if (Storage.isReady) {
            Storage.write(StorageKeys.spotlightMomDone, true);
          }
        },
      );
    });
  }

  void goTab(int index) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final next = index.clamp(0, 3);
    setState(() {
      _tab = next;
      _builtTabs.add(next);
    });
  }

  Widget _buildTab(int index) => switch (index) {
    0 => const MomHomeScreen(embedded: true),
    1 => const KitchenHubScreen(),
    2 => const HealthScreen(),
    _ => const StoriesScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final dark = isDarkOf(context);
    final brand = brandOf(context);
    final tabs = [
      (AppIcons.home, copy.tabToday),
      (AppIcons.meal, copy.tabKitchen),
      (AppIcons.health, copy.tabHealth),
      (AppIcons.book, copy.tabStories),
    ];

    return Scaffold(
      backgroundColor: pageBgOf(context),
      extendBody: true,
      body: RepaintBoundary(
        child: IndexedStack(
          index: _tab,
          children: [
            for (var i = 0; i < 4; i++)
              TickerMode(
                enabled: _tab == i,
                child: _builtTabs.contains(i)
                    ? _buildTab(i)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: cardColorOf(context).withValues(
                    alpha: dark ? 0.82 : 0.88,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.12)
                        : brand.withValues(alpha: 0.14),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.36 : 0.10),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (final (i, tab) in tabs.indexed)
                      Expanded(
                        child: _TabButton(
                          key: _tabKeys[i],
                          icon: tab.$1,
                          label: tab.$2,
                          selected: _tab == i,
                          onTap: () => goTab(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final dark = isDarkOf(context);
    final color = selected ? brand : mutedInkOf(context);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    brand.withValues(alpha: dark ? 0.26 : 0.16),
                    brand.withValues(alpha: dark ? 0.14 : 0.08),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? brand.withValues(alpha: 0.24)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              scale: selected ? 1.1 : 1,
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: appFont,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                height: 1.1,
              ),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
