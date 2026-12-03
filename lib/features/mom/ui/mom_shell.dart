import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../health/ui/health_screen.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../stories/ui/stories_screen.dart';
import 'kitchen_hub_screen.dart';
import 'mom_home_screen.dart';

/// Mom area with a stable bottom tab bar.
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

  void goTab(int index) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index.clamp(0, 3));
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final tabs = [
      (AppIcons.home, copy.tabToday),
      (AppIcons.meal, copy.tabKitchen),
      (AppIcons.health, copy.tabHealth),
      (AppIcons.book, copy.tabStories),
    ];

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: IndexedStack(
        index: _tab,
        children: const [
          MomHomeScreen(embedded: true),
          KitchenHubScreen(),
          HealthScreen(),
          StoriesScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(24),
            boxShadow: softShadowOf(context),
          ),
          child: Row(
            children: [
              for (final (i, tab) in tabs.indexed)
                Expanded(
                  child: _TabButton(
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
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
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
    final color = selected ? brand : mutedInkOf(context);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? brand.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? Border.all(color: brand.withValues(alpha: 0.22), width: 1)
              : Border.all(color: Colors.transparent, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              scale: selected ? 1.06 : 1,
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 5),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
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
