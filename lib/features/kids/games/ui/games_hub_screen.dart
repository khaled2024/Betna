import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/time_up_screen.dart';
import '../data/color_game.dart';
import '../data/count_game.dart';
import '../data/find_game.dart';
import '../data/game_progress.dart';
import '../data/memory_game.dart';
import '../data/mole_game.dart';
import '../data/more_game.dart';
import '../data/odd_game.dart';
import '../logic/games_provider.dart';
import '../../bedtime/bedtime_gate.dart';
import '../../bedtime/bedtime_story_screen.dart';
import 'color_game_screen.dart';
import 'count_game_screen.dart';
import 'dress_game_screen.dart';
import 'find_game_screen.dart';
import 'letters_game_screen.dart';
import 'pattern_game_screen.dart';
import 'puzzle_game_screen.dart';
import 'more_game_screen.dart';
import 'odd_game_screen.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';
import 'memory_game_screen.dart';
import 'mole_game_screen.dart';
import 'scavenger_game_screen.dart';
import 'snakes_game_screen.dart';
import 'soft_game_route.dart';
import 'ttt_game_screen.dart';

/// Opens the offline games. [returnToVideos] pops back to the player;
/// otherwise leaving the corner asks for the parent PIN.
Route<void> gamesHubRoute({bool returnToVideos = false}) => softGameRoute(
  builder: (_) => GamesHubScreen(returnToVideos: returnToVideos),
);

class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key, this.returnToVideos = false});

  final bool returnToVideos;

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.returnToVideos) unawaited(_setWakelock(true));
  }

  @override
  void dispose() {
    if (!widget.returnToVideos) unawaited(_setWakelock(false));
    dismissGameToast();
    super.dispose();
  }

  Future<void> _setWakelock(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  bool _timeAllowsPlay() {
    final settings = ref.read(kidSettingsProvider);
    final timeUp = isTimeUp(
      settings,
      ref.read(watchUsageProvider.notifier).todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (!timeUp) return true;
    replaceKidsWithTimeUp(context);
    return false;
  }

  void _open(Widget screen) {
    if (bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider))) {
      Navigator.push(
        context,
        softGameRoute(builder: (_) => const BedtimeLockedScreen()),
      );
      return;
    }
    if (!_timeAllowsPlay()) return;
    HapticFeedback.selectionClick();
    Navigator.push(context, softGameRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final progress = ref.watch(gameProgressProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;

    final games = <_HubGame>[
      _HubGame(
        emoji: '📸',
        title: copy.t('مستكشف الكاميرا', 'Camera Hunt'),
        subtitle: copy.t('صوّر الحاجات في الأوضة واكسب نجمة', 'Snap things around you & win stars'),
        color: const Color(0xFFDCF8E8),
        banner: const Color(0xFF1F8750),
        onTap: () => _open(const ScavengerGameScreen()),
      ),
      _HubGame(
        emoji: '🧩',
        title: copy.matchGameTitle,
        subtitle: _progressOr(
          copy,
          progress.memoryCleared,
          memoryPairCounts.length,
          copy.memoryGameSubtitle,
        ),
        color: const Color(0xFFFFE0EC),
        banner: const Color(0xFFE45C8A),
        onTap: () => _open(const MemoryLevelsScreen()),
      ),
      _HubGame(
        emoji: '🍎',
        title: copy.countGameTitle,
        subtitle: _progressOr(
          copy,
          progress.countCleared,
          countLevelMax.length,
          copy.countGameSubtitle,
        ),
        color: const Color(0xFFFFE8D2),
        banner: const Color(0xFFE07A3D),
        onTap: () => _open(
          CountGameScreen(
            level: nextGameLevel(progress.countCleared, countLevelMax.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '👀',
        title: copy.findGameTitle,
        subtitle: _progressOr(
          copy,
          progress.findCleared,
          findChoiceCounts.length,
          copy.findGameSubtitle,
        ),
        color: const Color(0xFFDFF3FF),
        banner: const Color(0xFF3E8ED0),
        onTap: () => _open(
          FindGameScreen(
            level: nextGameLevel(progress.findCleared, findChoiceCounts.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '🔍',
        title: copy.oddGameTitle,
        subtitle: _progressOr(
          copy,
          progress.oddCleared,
          oddTileCounts.length,
          copy.oddGameSubtitle,
        ),
        color: const Color(0xFFFFE4D6),
        banner: const Color(0xFFE06A4A),
        onTap: () => _open(
          OddGameScreen(
            level: nextGameLevel(progress.oddCleared, oddTileCounts.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '⭐',
        title: copy.moreGameTitle,
        subtitle: _progressOr(
          copy,
          progress.moreCleared,
          moreMinGap.length,
          copy.moreGameSubtitle,
        ),
        color: const Color(0xFFE3F8F1),
        banner: const Color(0xFF3AAA8A),
        onTap: () => _open(
          MoreGameScreen(
            level: nextGameLevel(progress.moreCleared, moreMinGap.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '🎨',
        title: copy.colorGameTitle,
        subtitle: _progressOr(
          copy,
          progress.colorCleared,
          colorChoiceCounts.length,
          copy.colorGameSubtitle,
        ),
        color: const Color(0xFFF3E8FF),
        banner: const Color(0xFF7A6AD8),
        onTap: () => _open(
          ColorGameScreen(
            level: nextGameLevel(
              progress.colorCleared,
              colorChoiceCounts.length,
            ),
          ),
        ),
      ),
      _HubGame(
        emoji: '🐹',
        title: copy.moleGameTitle,
        subtitle: _progressOr(
          copy,
          progress.moleCleared,
          moleStayMs.length,
          copy.moleGameSubtitle,
        ),
        color: const Color(0xFFE8F8D8),
        banner: const Color(0xFF5FA86A),
        onTap: () => _open(
          MoleGameScreen(
            level: nextGameLevel(progress.moleCleared, moleStayMs.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '✏️',
        title: copy.t('الحروف', 'Letters'),
        subtitle: copy.t('ارسم الحرف بإيدك', 'Trace the letter'),
        color: const Color(0xFFFFF4D2),
        banner: const Color(0xFFE0A020),
        onTap: () => _open(const LettersGameScreen()),
      ),
      _HubGame(
        emoji: '🖼️',
        title: copy.t('البازل', 'Puzzle'),
        subtitle: copy.t('رجّع الرسمة مكانها', 'Put the picture back'),
        color: const Color(0xFFE7F0FF),
        banner: const Color(0xFF4C7FD0),
        onTap: () => _open(const PuzzleGameScreen()),
      ),
      _HubGame(
        emoji: '👗',
        title: copy.t('البس الدمية', 'Dress up'),
        subtitle: copy.t('اختار اللبس', 'Pick the clothes'),
        color: const Color(0xFFFFE0F2),
        banner: const Color(0xFFD45C9A),
        onTap: () => _open(const DressGameScreen()),
      ),
      _HubGame(
        emoji: '🔷',
        title: copy.t('إيه اللي بعد كده', 'What next'),
        subtitle: copy.t('كمّل الصف', 'Finish the row'),
        color: const Color(0xFFE4F4FF),
        banner: const Color(0xFF3A9AD0),
        onTap: () => _open(const PatternGameScreen()),
      ),
      _HubGame(
        emoji: '🪜',
        title: copy.snakesGameTitle,
        subtitle: progress.snakesWins > 0
            ? copy.gameWinsLabel(progress.snakesWins)
            : copy.snakesGameSubtitle,
        color: const Color(0xFFFFF1C8),
        banner: const Color(0xFFD4A017),
        onTap: () => _open(const SnakesGameScreen()),
      ),
      _HubGame(
        emoji: '❌',
        title: copy.tttGameTitle,
        subtitle: progress.tttWins > 0
            ? copy.gameWinsLabel(progress.tttWins)
            : copy.tttGameSubtitle,
        color: const Color(0xFFE8E4FF),
        banner: const Color(0xFF7A6AD8),
        onTap: () => _open(const TttGameScreen()),
      ),
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kidsPlaySky, Color(0xFFF8FCFF), kidsPlaySkyDeep],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              EntranceAnimation(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(AppIcons.back, color: accent),
                        iconSize: 22,
                        tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.kidsGamesTitleFor(kid.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF243047),
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              copy.gamesPickSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF6B6475),
                                fontSize: 15,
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
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 700;
                    final columns = wide ? 3 : 2;
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 920),
                        child: GridView.builder(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: wide ? 0.92 : 0.86,
                              ),
                          itemCount: games.length,
                          itemBuilder: (context, index) {
                            final game = games[index];
                            return EntranceAnimation(
                              index: index,
                              child: _GameCard(game: game),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _progressOr(AppCopy copy, int cleared, int total, String description) {
  if (cleared <= 0) return description;
  return copy.gameClearedLabel(cleared, total);
}

class _HubGame {
  const _HubGame({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.banner,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final Color banner;
  final VoidCallback onTap;
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game});

  final _HubGame game;

  @override
  Widget build(BuildContext context) {
    final lip =
        Color.lerp(game.banner, const Color(0xFF1A1025), 0.25) ?? game.banner;
    return Pressable(
      onTap: game.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Color.lerp(game.color, Colors.white, 0.35) ?? game.color,
              game.color,
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            // Tactile 3D cartridge bottom edge
            BoxShadow(
              color: lip.withValues(alpha: 0.45),
              blurRadius: 0,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: game.banner.withValues(alpha: 0.24),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    // Soft radial spotlight behind the game icon
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, 0.05),
                            radius: 0.72,
                            colors: [
                              Colors.white.withValues(alpha: 0.9),
                              game.banner.withValues(alpha: 0.06),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Top glossy highlight streak
                    Positioned(
                      top: 8,
                      left: 16,
                      right: 16,
                      height: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.75),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: FloatingMotion(
                        distance: 5,
                        child: Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.75),
                            boxShadow: [
                              BoxShadow(
                                color: game.banner.withValues(alpha: 0.2),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: EmojiIcon(game.emoji, size: 54),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(game.banner, Colors.white, 0.08) ?? game.banner,
                      game.banner,
                      lip,
                    ],
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 11),
                    child: Column(
                      children: [
                        Text(
                          game.title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          game.subtitle,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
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

/// The three match levels. Back returns to the game list.
class MemoryLevelsScreen extends ConsumerStatefulWidget {
  const MemoryLevelsScreen({super.key});

  @override
  ConsumerState<MemoryLevelsScreen> createState() => _MemoryLevelsScreenState();
}

class _MemoryLevelsScreenState extends ConsumerState<MemoryLevelsScreen> {
  DateTime? _lockSaid;

  @override
  void dispose() {
    dismissGameToast();
    super.dispose();
  }

  void _openLevel(int level, bool unlocked) {
    final copy = ref.read(appCopyProvider);
    if (!unlocked) {
      final now = DateTime.now();
      if (_lockSaid != null &&
          now.difference(_lockSaid!) < const Duration(milliseconds: 1500)) {
        return;
      }
      _lockSaid = now;
      HapticFeedback.lightImpact();
      showGameToast(context, emoji: '🔒', message: copy.memoryLockedHint);
      return;
    }
    final settings = ref.read(kidSettingsProvider);
    final timeUp = isTimeUp(
      settings,
      ref.read(watchUsageProvider.notifier).todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (timeUp) {
      replaceKidsWithTimeUp(context);
      return;
    }
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      softGameRoute(builder: (_) => MemoryGameScreen(level: level)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final progress = ref.watch(gameProgressProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kidsPlaySky, Color(0xFFF8FCFF), kidsPlaySkyDeep],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(AppIcons.back, color: accent),
                      iconSize: 22,
                      tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.matchGameTitle,
                            style: const TextStyle(
                              color: Color(0xFF243047),
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            copy.memoryGameSubtitle,
                            style: const TextStyle(
                              color: Color(0xFF6B6475),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    final cards = [
                      for (
                        var level = 0;
                        level < memoryPairCounts.length;
                        level++
                      )
                        EntranceAnimation(
                          index: level,
                          child: _LevelCard(
                            emoji: memoryLevelEmoji[level],
                            title: copy.memoryLevelName(level),
                            subtitle: copy.memoryLevelPairs(
                              memoryPairCounts[level],
                            ),
                            unlocked: memoryLevelUnlocked(
                              level: level,
                              cleared: progress.memoryCleared,
                            ),
                            cleared: level < progress.memoryCleared,
                            onTap: () => _openLevel(
                              level,
                              memoryLevelUnlocked(
                                level: level,
                                cleared: progress.memoryCleared,
                              ),
                            ),
                          ),
                        ),
                    ];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 840),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          child: wide
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 16),
                                      Expanded(child: cards[i]),
                                    ],
                                  ],
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      if (i > 0) const SizedBox(height: 12),
                                      Expanded(child: cards[i]),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.unlocked,
    required this.cleared,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final bool unlocked;
  final bool cleared;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1 : 0.55,
      child: Pressable(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: unlocked
                  ? const [Colors.white, Color(0xFFFFF4F8)]
                  : const [Color(0xFFF4F4F6), Color(0xFFECECF0)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: cleared ? const Color(0xFF7BC47F) : Colors.white,
              width: 3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A2A1E3C),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  unlocked
                      ? FloatingMotion(
                          distance: 5,
                          child: EmojiIcon(emoji, size: 72),
                        )
                      : const EmojiIcon('🔒', size: 72),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1F1B24),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cleared ? '✓  $subtitle' : subtitle,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: cleared
                          ? const Color(0xFF3F8F4A)
                          : const Color(0xFF5E5868),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
