import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/ttt_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Modern Arcade Tic-Tac-Toe with Play-vs-Robot or 2-Player Parent mode,
/// live session scoreboard, and glowing winning 3-in-a-row line highlight.
class TttGameScreen extends ConsumerStatefulWidget {
  const TttGameScreen({super.key});

  @override
  ConsumerState<TttGameScreen> createState() => _TttGameScreenState();
}

class _TttGameScreenState extends ConsumerState<TttGameScreen> {
  var _board = TttBoard.empty();
  var _celebrated = false;
  var _vsBot = false;
  var _botThinking = false;
  var _kidScore = 0;
  var _oppScore = 0;
  var _seed = 1;
  Timer? _botTimer;

  @override
  void dispose() {
    _botTimer?.cancel();
    super.dispose();
  }

  void _setMode(bool bot) {
    if (_vsBot == bot) return;
    HapticFeedback.selectionClick();
    _botTimer?.cancel();
    setState(() {
      _vsBot = bot;
      _botThinking = false;
      _board = TttBoard.empty();
      _celebrated = false;
    });
  }

  void _tap(int index) {
    if (_board.finished || _botThinking) return;
    final next = _board.play(index);
    if (identical(next, _board)) return;
    HapticFeedback.selectionClick();
    _applyMove(next);

    if (_vsBot && !next.finished && !next.kidTurn) {
      setState(() => _botThinking = true);
      _botTimer?.cancel();
      _botTimer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted || !_vsBot) return;
        final move = _board.pickBotMove(_seed++);
        setState(() => _botThinking = false);
        if (move != null) {
          HapticFeedback.lightImpact();
          _applyMove(_board.play(move));
        }
      });
    }
  }

  void _applyMove(TttBoard next) {
    setState(() => _board = next);
    final copy = ref.read(appCopyProvider);
    final girl = ref.read(profilesProvider)[ProfileId.kid]!.kidGender.isGirl;
    final winner = next.winner;
    if (winner == TttWinner.none) {
      if (!_vsBot) {
        showGameToast(
          context,
          emoji: next.kidTurn ? (girl ? '👧' : '👦') : '👩',
          message: next.kidTurn ? copy.tttKidTurn(girl) : copy.tttParentTurn,
        );
      }
      return;
    }
    if (_celebrated) return;
    _celebrated = true;
    if (winner == TttWinner.kid) {
      setState(() => _kidScore++);
      showGameToast(context, emoji: '🎉', message: copy.tttKidWin(girl));
      ref.read(gameProgressProvider.notifier).addTttWin();
    } else if (winner == TttWinner.parent) {
      setState(() => _oppScore++);
      showGameToast(
        context,
        emoji: _vsBot ? '🤖' : '✨',
        message: _vsBot
            ? copy.t('الروبوت كسب الجولة دي! حاول تاني 🤖', 'Robot won this round! Try again 🤖')
            : copy.tttParentWin,
      );
    } else {
      showGameToast(context, emoji: '🤝', message: copy.tttDraw);
    }
  }

  void _again() {
    _botTimer?.cancel();
    setState(() {
      _board = TttBoard.empty();
      _celebrated = false;
      _botThinking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final dark = isDarkOf(context);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final girl = kid.kidGender.isGirl;
    final winLine = _board.winningLine.toSet();
    final oppName = _vsBot
        ? copy.t('الروبوت', 'Robot')
        : copy.pickLang(arF: 'ماما', arM: 'ولي الأمر', en: 'Parent');

    final turnText = _board.finished
        ? switch (_board.winner) {
            TttWinner.kid => copy.tttKidWin(girl),
            TttWinner.parent => _vsBot
                ? copy.t('الروبوت كسب 🤖', 'Robot wins! 🤖')
                : copy.tttParentWin,
            TttWinner.draw => copy.tttDraw,
            TttWinner.none => '',
          }
        : _botThinking
        ? copy.t('الروبوت بيفكّر...', 'Robot is thinking...')
        : (_board.kidTurn
              ? copy.tttKidTurn(girl)
              : (_vsBot ? copy.t('دور الروبوت', 'Robot’s turn') : copy.tttParentTurn));

    return KidsPlayFrame(
      title: copy.tttGameTitle,
      world: GameWorld.arcade,
      child: Column(
        children: [
          // Mode Switcher: 2 Players vs Robot
          Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: cardColorOf(context).withValues(alpha: dark ? 0.9 : 0.94),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: hairlineOf(context)),
              boxShadow: softShadowOf(context),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ModePill(
                  emoji: '👩',
                  label: copy.t('مع ماما/بابا', '2 Players'),
                  selected: !_vsBot,
                  color: accent,
                  onTap: () => _setMode(false),
                ),
                const SizedBox(width: 4),
                _ModePill(
                  emoji: '🤖',
                  label: copy.t('ضد الروبوت', 'vs Robot'),
                  selected: _vsBot,
                  color: const Color(0xFF7C3AED),
                  onTap: () => _setMode(true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Scoreboard Turn Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Row(
                children: [
                  Expanded(
                    child: _TurnChip(
                      emoji: '❌',
                      label: kid.name,
                      score: _kidScore,
                      active: !_board.finished && _board.kidTurn,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TurnChip(
                      emoji: '⭕',
                      label: oppName,
                      score: _oppScore,
                      active: !_board.finished && !_board.kidTurn,
                      color: const Color(0xFF4A90D9),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ArcadePromptPill(
            emoji: _board.finished ? '🏆' : (_board.kidTurn ? '❌' : '⭕'),
            text: turnText,
            accent: _board.kidTurn ? accent : const Color(0xFF4A90D9),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side =
                    ((constraints.maxWidth < constraints.maxHeight
                                ? constraints.maxWidth
                                : constraints.maxHeight) -
                            18)
                        .clamp(160.0, 440.0);
                return Center(
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? const [
                                  Color(0xFF2B2246),
                                  Color(0xFF211A38),
                                  Color(0xFF19132C),
                                ]
                              : const [
                                  Color(0xFFEAC59A),
                                  Color(0xFFD6A472),
                                  Color(0xFFBC8552),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: dark
                              ? const Color(0xFF6B5CE7).withValues(alpha: 0.45)
                              : const Color(0xFFF6DFC2),
                          width: 3.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: dark
                                ? const Color(0xFF0E0A1B)
                                : const Color(0xFF8E5D32),
                            blurRadius: 0,
                            offset: const Offset(0, 8),
                          ),
                          const BoxShadow(
                            color: Color(0x282A1E3C),
                            blurRadius: 24,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                              ),
                          itemCount: 9,
                          itemBuilder: (context, index) {
                            final mark = _board.cells[index];
                            return _Cell(
                              key: ValueKey('ttt-$index-${mark.name}'),
                              mark: mark,
                              accent: accent,
                              dark: dark,
                              highlightWin: winLine.contains(index),
                              onTap: _board.finished ? null : () => _tap(index),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_board.finished) KidsWinBar(accent: accent, onAgain: _again),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: appFont,
                color: selected ? Colors.white : mutedInkOf(context),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TurnChip extends StatelessWidget {
  const _TurnChip({
    required this.emoji,
    required this.label,
    required this.score,
    required this.active,
    required this.color,
  });

  final String emoji;
  final String label;
  final int score;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: dark ? 0.26 : 0.16)
            : cardColorOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color : hairlineOf(context),
          width: active ? 2.4 : 1.3,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          EmojiIcon(emoji, size: 20),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: appFont,
                color: active ? color : inkOf(context),
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '$score',
              style: TextStyle(
                fontFamily: appFont,
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.mark,
    required this.accent,
    required this.dark,
    required this.highlightWin,
    required this.onTap,
  });

  final TttMark mark;
  final Color accent;
  final bool dark;
  final bool highlightWin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final filled = mark != TttMark.empty;
    final kid = mark == TttMark.kid;
    final cellAccent = highlightWin
        ? const Color(0xFF22C55E)
        : (kid ? accent : const Color(0xFF4A90D9));

    return Pressable(
      onTap: filled ? null : onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: filled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: highlightWin
                      ? (dark
                            ? const [Color(0xFF1F4B32), Color(0xFF163524)]
                            : const [Color(0xFFECFDF5), Color(0xFFBBF7D0)])
                      : dark
                      ? [
                          const Color(0xFF332954),
                          Color.lerp(const Color(0xFF251E3E), cellAccent, 0.25)!,
                        ]
                      : [
                          Colors.white,
                          Color.lerp(cellAccent, Colors.white, 0.78)!,
                        ],
                )
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [Color(0xFF1F1836), Color(0xFF282044)]
                      : const [Color(0xFFC49263), Color(0xFFD7A87A)],
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: filled
                ? cellAccent
                : (dark
                      ? Colors.white.withValues(alpha: 0.12)
                      : const Color(0xFF9C6C40).withValues(alpha: 0.45)),
            width: highlightWin ? 3.2 : (filled ? 2.4 : 1.5),
          ),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: cellAccent.withValues(alpha: 0.35),
                    blurRadius: highlightWin ? 14 : 0,
                    offset: Offset(0, highlightWin ? 0 : 4),
                  ),
                ]
              : const [],
        ),
        child: Center(
          child: AnimatedScale(
            scale: highlightWin ? 1.14 : (filled ? 1 : 0.55),
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 240),
            curve: Curves.easeOutBack,
            child: filled
                ? EmojiIcon(kid ? '❌' : '⭕', size: 50)
                : Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (dark ? Colors.white : const Color(0xFF8C5D33))
                          .withValues(alpha: 0.28),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
