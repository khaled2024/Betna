import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/ttt_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Kid vs parent on one phone. Soft taps, no voice.
class TttGameScreen extends ConsumerStatefulWidget {
  const TttGameScreen({super.key});

  @override
  ConsumerState<TttGameScreen> createState() => _TttGameScreenState();
}

class _TttGameScreenState extends ConsumerState<TttGameScreen> {
  var _board = TttBoard.empty();
  var _celebrated = false;

  void _tap(int index) {
    if (_board.finished) return;
    final next = _board.play(index);
    if (identical(next, _board)) return;
    HapticFeedback.selectionClick();
    setState(() => _board = next);
    final copy = ref.read(appCopyProvider);
    final girl = ref.read(profilesProvider)[ProfileId.kid]!.kidGender.isGirl;
    final winner = next.winner;
    if (winner == TttWinner.none) {
      showGameToast(
        context,
        emoji: next.kidTurn ? (girl ? '👧' : '👦') : '👩',
        message: next.kidTurn ? copy.tttKidTurn(girl) : copy.tttParentTurn,
      );
      return;
    }
    if (_celebrated) return;
    _celebrated = true;
    if (winner == TttWinner.kid) {
      showGameToast(context, emoji: '🎉', message: copy.tttKidWin(girl));
      ref.read(gameProgressProvider.notifier).addTttWin();
    } else if (winner == TttWinner.parent) {
      showGameToast(context, emoji: '✨', message: copy.tttParentWin);
    } else {
      showGameToast(context, emoji: '🤝', message: copy.tttDraw);
    }
  }

  void _again() {
    setState(() {
      _board = TttBoard.empty();
      _celebrated = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final girl = kid.kidGender.isGirl;
    final turnText = _board.finished
        ? switch (_board.winner) {
            TttWinner.kid => copy.tttKidWin(girl),
            TttWinner.parent => copy.tttParentWin,
            TttWinner.draw => copy.tttDraw,
            TttWinner.none => '',
          }
        : (_board.kidTurn ? copy.tttKidTurn(girl) : copy.tttParentTurn);

    return KidsPlayFrame(
      title: copy.tttGameTitle,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _TurnChip(
                    emoji: '❌',
                    label: kid.name,
                    active: !_board.finished && _board.kidTurn,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TurnChip(
                    emoji: '⭕',
                    label: copy.pickLang(
                      arF: 'ماما',
                      arM: 'ولي الأمر',
                      en: 'Parent',
                    ),
                    active: !_board.finished && !_board.kidTurn,
                    color: const Color(0xFF4A90D9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            turnText,
            style: const TextStyle(
              color: Color(0xFF3D3550),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.tttGameHint(kid.name),
            style: const TextStyle(
              color: Color(0xFF6B6475),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side =
                    (constraints.maxWidth < constraints.maxHeight
                        ? constraints.maxWidth
                        : constraints.maxHeight) -
                    16;
                return Center(
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFEAC59A),
                            Color(0xFFD6A472),
                            Color(0xFFBC8552),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: const Color(0xFFF6DFC2),
                          width: 3.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF8E5D32),
                            blurRadius: 0,
                            offset: Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Color(0x282A1E3C),
                            blurRadius: 24,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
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

class _TurnChip extends StatelessWidget {
  const _TurnChip({
    required this.emoji,
    required this.label,
    required this.active,
    required this.color,
  });

  final String emoji;
  final String label;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.18) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color : const Color(0x22000000),
          width: active ? 2.5 : 1.5,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          EmojiIcon(emoji, size: 22),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? color : const Color(0xFF5E5868),
                fontWeight: FontWeight.w800,
                fontSize: 14,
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
    required this.onTap,
  });

  final TttMark mark;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final filled = mark != TttMark.empty;
    final kid = mark == TttMark.kid;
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
                  colors: kid
                      ? [
                          Colors.white,
                          Color.lerp(accent, Colors.white, 0.78)!,
                        ]
                      : const [Colors.white, Color(0xFFDCEBFF)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFC49263), Color(0xFFD7A87A)],
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: filled
                ? (kid ? accent : const Color(0xFF4A90D9))
                : const Color(0xFF9C6C40).withValues(alpha: 0.45),
            width: filled ? 2.5 : 1.5,
          ),
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: (kid ? accent : const Color(0xFF4A90D9)).withValues(
                      alpha: 0.35,
                    ),
                    blurRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                  const BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 10,
                    offset: Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Center(
          child: AnimatedScale(
            scale: filled ? 1 : 0.55,
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 240),
            curve: Curves.easeOutBack,
            child: filled
                ? EmojiIcon(kid ? '❌' : '⭕', size: 52)
                : Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF8C5D33).withValues(alpha: 0.32),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
