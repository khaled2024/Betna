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
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: tactileDecoration(
              fill: cardColorOf(context),
              border: hairlineOf(context),
              rim: dark ? const Color(0xFF0E0C10) : tactileRim,
              radius: 99,
              borderWidth: 1.5,
              rimHeight: 3.5,
              dark: dark,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (i, tab) in tabs.indexed)
                  Expanded(
                    flex: _tab == i ? 3 : 2,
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
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 44,
        padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 6),
        decoration: BoxDecoration(
          color: selected
              ? brand.withValues(alpha: dark ? 0.22 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            if (selected) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
