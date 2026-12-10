import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icons.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/kids_providers.dart';
import '../logic/stars_provider.dart';
import 'player/kids_player_screen.dart';
import 'pin_dialog.dart';

const _extraSeconds = 15 * 60;

/// Replaces the kids corner (player, games, or both) with the time-up screen.
void replaceKidsWithTimeUp(BuildContext context) {
  Navigator.of(context)
      .pushAndRemoveUntil(timeUpRoute(), (route) => route.isFirst);
}

Route<void> timeUpRoute() => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 500),
  pageBuilder: (_, _, _) => const TimeUpScreen(),
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

enum _Unlock { star, extra, exit }

class TimeUpScreen extends ConsumerWidget {
  const TimeUpScreen({super.key});

  Future<void> _parentUnlock(BuildContext context, WidgetRef ref) async {
    if (!await requestParentPin(context, ref) || !context.mounted) return;
    final stars = ref.read(starsProvider);
    final copy = ref.read(appCopyProvider);
    final choice = await showIosActionSheet<_Unlock>(
      context,
      title: copy.g(
        'ماما عاوزة إيه؟',
        'ولي الأمر عاوز إيه؟',
        'What does parent want?',
      ),
      actions: [
        if (stars.behaviors.isNotEmpty)
          IosAction(
            copy.t(
              'اديها نجمة ⭐ (+${stars.minutesPerStar} دقايق)',
              'Give a star ⭐ (+${stars.minutesPerStar} min)',
            ),
            _Unlock.star,
          ),
        IosAction(
          copy.g('زوّدي ربع ساعة', 'زوّد ربع ساعة', 'Add 15 minutes'),
          _Unlock.extra,
        ),
        IosAction(
          copy.g('اخرجي من الركن', 'اخرج من الركن', 'Exit kids corner'),
          _Unlock.exit,
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    switch (choice) {
      case _Unlock.star:
        final label = await showIosActionSheet<String>(
          context,
          title: copy.t('النجمة على إيه؟', 'Star for what?'),
          actions: [
            for (final b in stars.behaviors)
              IosAction('${b.emoji} ${b.label}', b.label),
          ],
        );
        if (label == null || !context.mounted) return;
        await ref.read(starsProvider.notifier).give(label);
        final timeUp = isTimeUp(
          ref.read(kidSettingsProvider),
          ref.read(watchUsageProvider.notifier).todaySeconds,
          bonusMinutes: ref.read(starsProvider).bonusMinutes,
        );
        if (!timeUp && context.mounted) {
          Navigator.pushReplacement(
            context,
            CupertinoPageRoute(
              builder: (_) => const KidsPlayerScreen(lockExit: true),
            ),
          );
        }
      case _Unlock.extra:
        await ref.read(watchUsageProvider.notifier).giveBack(_extraSeconds);
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            CupertinoPageRoute(
              builder: (_) => const KidsPlayerScreen(lockExit: true),
            ),
          );
        }
      case _Unlock.exit:
        Navigator.pop(context);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2B2A5A), Color(0xFF6C5BA7)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: EntranceAnimation(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FloatingMotion(
                        distance: 12,
                        child: EmojiIcon('🌙', size: 100),
                      ),
                      const SizedBox(height: 8),
                      const EmojiIcon('😴', size: 56),
                      const SizedBox(height: 28),
                      Text(
                        copy.timeUpTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        copy.t(
                          'يلا نلعب حاجة تانية',
                          'Let’s play something else',
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        copy.g(
                          'كل نجمة بتاخديها من ماما بتزوّد وقت الفيديوهات ⭐',
                          'كل نجمة بتاخدها من ولي الأمر بتزوّد وقت الفيديوهات ⭐',
                          'Every star from a parent adds more video time ⭐',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white60,
                        ),
                      ),
                      const SizedBox(height: 48),
                      CupertinoButton(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(30),
                        onPressed: () => _parentUnlock(context, ref),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              AppIcons.lock,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              copy.g('ماما بس', 'ولي الأمر بس', 'Parent only'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
