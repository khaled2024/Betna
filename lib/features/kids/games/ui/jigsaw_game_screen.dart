import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/game_sfx.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import '../data/jigsaw_game.dart';

enum _JigsawStage { gallery, difficulty, playing }

/// Realistic Interlocking Jigsaw Puzzle Studio:
/// - Warm sunlit wooden desk backdrop (Light honey-oak / Dark walnut)
/// - 6 realistic storybook-illustrated scenes
/// - 4 colored 3D jigsaw difficulty buttons (6, 12, 20, 35 pieces) with star tracking
/// - True interlocking curved jigsaw pieces with drag-and-drop AND tap-to-snap!
class JigsawGameScreen extends ConsumerStatefulWidget {
  const JigsawGameScreen({super.key});

  @override
  ConsumerState<JigsawGameScreen> createState() => _JigsawGameScreenState();
}

class _JigsawGameScreenState extends ConsumerState<JigsawGameScreen> {
  _JigsawStage _stage = _JigsawStage.gallery;
  JigsawScene _scene = jigsawScenes.first;
  JigsawDifficulty _difficulty = JigsawDifficulty.easy;
  late JigsawEdgeGrid _edges = JigsawEdgeGrid(cols: 3, rows: 2, seed: 7);

  Set<String> _earnedStars = {};
  final Set<int> _placed = {};
  List<int> _trayOrder = [];
  int? _selectedPiece;
  int? _hintPiece;
  int? _justPlacedPiece;
  bool _showGhost = true;
  bool _won = false;
  Timer? _hintTimer;
  Timer? _snapTimer;

  @override
  void initState() {
    super.initState();
    _earnedStars = readJigsawStars();
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _snapTimer?.cancel();
    super.dispose();
  }

  void _openDifficulty(JigsawScene scene) {
    HapticFeedback.selectionClick();
    setState(() {
      _scene = scene;
      _stage = _JigsawStage.difficulty;
    });
  }

  void _startPuzzle(JigsawDifficulty diff) {
    HapticFeedback.mediumImpact();
    final rng = math.Random(
      _scene.id.hashCode ^ diff.total ^ DateTime.now().millisecondsSinceEpoch,
    );
    final total = diff.total;
    final list = [for (var i = 0; i < total; i++) i]..shuffle(rng);
    setState(() {
      _difficulty = diff;
      _edges = JigsawEdgeGrid(
        cols: diff.cols,
        rows: diff.rows,
        seed: _scene.id.hashCode,
      );
      _placed.clear();
      _trayOrder = list;
      _selectedPiece = null;
      _hintPiece = null;
      _justPlacedPiece = null;
      _showGhost = true;
      _won = false;
      _stage = _JigsawStage.playing;
    });
  }

  void _triggerHint() {
    if (_won) return;
    final remaining = [
      for (final p in _trayOrder)
        if (!_placed.contains(p)) p,
    ];
    if (remaining.isEmpty) return;
    HapticFeedback.selectionClick();
    final pick = _selectedPiece != null && !_placed.contains(_selectedPiece)
        ? _selectedPiece!
        : remaining.first;
    _hintTimer?.cancel();
    setState(() {
      _selectedPiece = pick;
      _hintPiece = pick;
    });
    _hintTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _hintPiece = null);
    });
  }

  Future<void> _snapPiece(int pieceIndex) async {
    if (_won || _placed.contains(pieceIndex)) return;
    HapticFeedback.mediumImpact();
    GameSfx.snap();
    _snapTimer?.cancel();
    setState(() {
      _placed.add(pieceIndex);
      if (_selectedPiece == pieceIndex) _selectedPiece = null;
      if (_hintPiece == pieceIndex) _hintPiece = null;
      _justPlacedPiece = pieceIndex;
    });
    _snapTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _justPlacedPiece = null);
    });

    if (_placed.length >= _difficulty.total) {
      await _onWin();
    }
  }

  Future<void> _onWin() async {
    setState(() => _won = true);
    HapticFeedback.heavyImpact();
    GameSfx.win();
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    final updated = await recordJigsawStar(_scene.id, _difficulty);
    if (mounted) setState(() => _earnedStars = updated);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(
            copy.t(
              'بازل ${_scene.titleAr} ${_scene.emoji}',
              '${_scene.titleEn} Jigsaw ${_scene.emoji}',
            ),
          );
    } catch (_) {}
    if (!mounted) return;
    showAppToast(
      context,
      copy.t(
        'ممتاز! ركّبت صورة «${_scene.titleAr}» بالكامل وكسبت نجمة ⭐🧩',
        'Awesome! Completed ${_scene.titleEn} + a star ⭐🧩',
      ),
      celebrate: true,
    );
  }

  void _handleBack() {
    HapticFeedback.selectionClick();
    if (_stage == _JigsawStage.playing) {
      setState(() => _stage = _JigsawStage.difficulty);
    } else if (_stage == _JigsawStage.difficulty) {
      setState(() => _stage = _JigsawStage.gallery);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = isDarkOf(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _WoodenDeskPainter(dark: dark)),
          ),
          SafeArea(
            child: switch (_stage) {
              _JigsawStage.gallery => _buildGallery(copy, ar, dark),
              _JigsawStage.difficulty => _buildDifficultyPicker(copy, ar, dark),
              _JigsawStage.playing => _buildPlayingBoard(copy, ar, dark),
            },
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // STAGE 1: Realistic Scene Gallery
  // -------------------------------------------------------------------------
  Widget _buildGallery(AppCopy copy, bool ar, bool dark) {
    final totalPossible = jigsawScenes.length * JigsawDifficulty.values.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            children: [
              _WoodCircleButton(
                icon: AppIcons.back,
                color: const Color(0xFF53B81D),
                onTap: _handleBack,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Center(
                  child: _CreamTitlePill(
                    text: copy.t('بازل الصور الواقعية 🧩', 'Realistic Jigsaw 🧩'),
                    dark: dark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xE6281E17)
                      : const Color(0xF5FFFDF7),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                    width: 1.8,
                  ),
                ),
                child: Text(
                  '⭐ ${_earnedStars.length}/$totalPossible',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: dark
                        ? const Color(0xFFFFD166)
                        : const Color(0xFF8C5300),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 660 ? 3 : 2;
              return GridView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.98,
                ),
                itemCount: jigsawScenes.length,
                itemBuilder: (context, i) {
                  final scene = jigsawScenes[i];
                  final starsForScene = JigsawDifficulty.values
                      .where(
                        (d) => _earnedStars.contains(jigsawStarKey(scene.id, d)),
                      )
                      .length;
                  return Pressable(
                    key: ValueKey('jigsaw-scene-${scene.id}'),
                    onTap: () => _openDifficulty(scene),
                    child: Container(
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xFF2B211A)
                            : const Color(0xFFFFFBF4),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: dark
                              ? const Color(0xFF5A4435)
                              : Colors.white,
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x382B1606),
                            blurRadius: 16,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 68,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    scene.assetPath,
                                    fit: BoxFit.cover,
                                    cacheWidth: 480,
                                    errorBuilder: (_, _, _) => ColoredBox(
                                      color: scene.accent.withValues(
                                        alpha: 0.25,
                                      ),
                                      child: Center(
                                        child: Text(
                                          scene.emoji,
                                          style: const TextStyle(fontSize: 44),
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Subtle decorative jigsaw cut overlay
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.45,
                                        ),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (var s = 0; s < 4; s++)
                                            Icon(
                                              s < starsForScene
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              size: 13,
                                              color: s < starsForScene
                                                  ? const Color(0xFFFFD54F)
                                                  : Colors.white70,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 32,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      scene.emoji,
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        scene.title(ar),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w900,
                                          color: dark
                                              ? const Color(0xFFFFF4E6)
                                              : const Color(0xFF2B2118),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // STAGE 2: 4-Piece Colored 3D Difficulty Picker (Matching Screenshot 2!)
  // -------------------------------------------------------------------------
  Widget _buildDifficultyPicker(AppCopy copy, bool ar, bool dark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              _WoodCircleButton(
                icon: AppIcons.back,
                color: const Color(0xFF53B81D),
                onTap: _handleBack,
              ),
              const Spacer(),
              // Framed mini preview of selected scene
              Container(
                width: 68,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x30000000),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9.5),
                  child: Image.asset(
                    _scene.assetPath,
                    fit: BoxFit.cover,
                    cacheWidth: 200,
                    errorBuilder: (_, _, _) =>
                        Center(child: Text(_scene.emoji)),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CreamTitlePill(
                    text: _scene.title(ar),
                    dark: dark,
                    fontSize: 22,
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= 560;
                      final cards = [
                        for (final diff in JigsawDifficulty.values)
                          _DifficultyJigsawButton(
                            key: ValueKey('jigsaw-diff-${diff.id}'),
                            difficulty: diff,
                            arabic: ar,
                            earnedStar: _earnedStars.contains(
                              jigsawStarKey(_scene.id, diff),
                            ),
                            dark: dark,
                            onTap: () => _startPuzzle(diff),
                          ),
                      ];
                      if (wide) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              if (i > 0) const SizedBox(width: 14),
                              Flexible(child: cards[i]),
                            ],
                          ],
                        );
                      }
                      return Wrap(
                        spacing: 18,
                        runSpacing: 18,
                        alignment: WrapAlignment.center,
                        children: cards,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // STAGE 3: Interactive Interlocking Jigsaw Board (Matching Screenshot 1!)
  // -------------------------------------------------------------------------
  Widget _buildPlayingBoard(AppCopy copy, bool ar, bool dark) {
    final remaining = [
      for (final p in _trayOrder)
        if (!_placed.contains(p)) p,
    ];

    return Column(
      children: [
        // Top HUD Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: Row(
            children: [
              _WoodCircleButton(
                icon: AppIcons.back,
                color: const Color(0xFF53B81D),
                onTap: _handleBack,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CreamTitlePill(
                  text: '${_scene.title(ar)} · ${_placed.length}/${_difficulty.total}',
                  dark: dark,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              _WoodCircleButton(
                icon: _showGhost
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                color: const Color(0xFF9333EA),
                tooltip: copy.t('صورة إرشادية', 'Guide preview'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showGhost = !_showGhost);
                },
              ),
              const SizedBox(width: 6),
              _WoodCircleButton(
                icon: Icons.lightbulb_rounded,
                color: const Color(0xFFF59E0B),
                tooltip: copy.t('تلميح', 'Hint'),
                onTap: _triggerHint,
              ),
            ],
          ),
        ),

        // Main Responsive Board + Frosted Tray
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;

              if (wide) {
                // Landscape / Tablet: Frosted Piece Tray on side + Giant 3:2 Board
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Row(
                    children: [
                      if (!_won) ...[
                        SizedBox(
                          width: (constraints.maxWidth * 0.28).clamp(
                            180.0,
                            270.0,
                          ),
                          child: _buildPieceTray(
                            remaining,
                            dark: dark,
                            horizontal: false,
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(child: _buildBoardFrame(dark)),
                    ],
                  ),
                );
              }

              // Portrait Phone: Big 3:2 Board on top + Frosted Horizontal Piece Tray below
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Column(
                  children: [
                    Expanded(flex: 65, child: _buildBoardFrame(dark)),
                    const SizedBox(height: 10),
                    if (_won)
                      _buildWinActions(copy, ar)
                    else
                      Expanded(
                        flex: 35,
                        child: _buildPieceTray(
                          remaining,
                          dark: dark,
                          horizontal: true,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),

        if (_won && MediaQuery.sizeOf(context).width >= 640)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: _buildWinActions(copy, ar),
          ),
      ],
    );
  }

  Widget _buildWinActions(AppCopy copy, bool ar) {
    final nextDiffIdx = _difficulty.index + 1;
    final hasNextDiff = nextDiffIdx < JigsawDifficulty.values.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: GlowButton(
            label: copy.t('لوحة تانية 🖼️', 'More scenes 🖼️'),
            height: 56,
            colors: const [Color(0xFF1E7CF0), Color(0xFF0EA5E9)],
            foreground: Colors.white,
            onTap: () => setState(() => _stage = _JigsawStage.gallery),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlowButton(
            label: hasNextDiff
                ? copy.t(
                    'المستوى الجاي (${JigsawDifficulty.values[nextDiffIdx].countLabel(ar)}) ⭐',
                    'Next (${JigsawDifficulty.values[nextDiffIdx].total}) ⭐',
                  )
                : copy.t('العب تاني 🔄', 'Play again 🔄'),
            height: 56,
            colors: const [Color(0xFF53B81D), Color(0xFF22C55E)],
            foreground: Colors.white,
            onTap: () => _startPuzzle(
              hasNextDiff
                  ? JigsawDifficulty.values[nextDiffIdx]
                  : _difficulty,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBoardFrame(bool dark) {
    return Center(
      child: AspectRatio(
        aspectRatio: 3 / 2,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF3A2D23) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40261204),
                blurRadius: 22,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: LayoutBuilder(
                builder: (context, c) {
                  final boardSize = c.biggest;
                  final cellW = boardSize.width / _difficulty.cols;
                  final cellH = boardSize.height / _difficulty.rows;
                  final tabPadX = cellW * jigsawTabRatio * 1.15;
                  final tabPadY = cellH * jigsawTabRatio * 1.15;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // 1. Faint Translucent Guide Image (or solid cream board if toggled off)
                      ColoredBox(
                        color: dark
                            ? const Color(0xFF231B16)
                            : const Color(0xFFF6EFE6),
                      ),
                      if (_showGhost || _won)
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: _won ? 1.0 : 0.34,
                          child: Image.asset(
                            _scene.assetPath,
                            fit: BoxFit.cover,
                            cacheWidth: 960,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),

                      // 2. Crisp Curved Interlocking Jigsaw Cutlines on the board
                      if (!_won)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _BoardCutlinesPainter(
                              cols: _difficulty.cols,
                              rows: _difficulty.rows,
                              edges: _edges,
                              placed: _placed,
                              hintPiece: _hintPiece,
                              dark: dark,
                            ),
                          ),
                        ),

                      // 3. Placed Interlocking Pieces (positioned pixel-accurately!)
                      for (final pieceIdx in _placed)
                        Builder(
                          builder: (context) {
                            final r = pieceIdx ~/ _difficulty.cols;
                            final c = pieceIdx % _difficulty.cols;
                            final pieceEdges = _edges.edgesFor(r, c);
                            final justSnapped = _justPlacedPiece == pieceIdx;
                            return Positioned(
                              left: c * cellW - tabPadX,
                              top: r * cellH - tabPadY,
                              width: cellW + tabPadX * 2,
                              height: cellH + tabPadY * 2,
                              child: IgnorePointer(
                                child: AnimatedScale(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutBack,
                                  scale: justSnapped ? 1.04 : 1.0,
                                  child: _InterlockingPieceGraphic(
                                    assetPath: _scene.assetPath,
                                    cols: _difficulty.cols,
                                    rows: _difficulty.rows,
                                    row: r,
                                    col: c,
                                    edges: pieceEdges,
                                    cellW: cellW,
                                    cellH: cellH,
                                    padX: tabPadX,
                                    padY: tabPadY,
                                    showBevel: !_won,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // 4. Interactive DragTarget + Tap-to-Snap Slot Grid
                      if (!_won)
                        for (var idx = 0; idx < _difficulty.total; idx++)
                          if (!_placed.contains(idx))
                            Positioned(
                              left: (idx % _difficulty.cols) * cellW,
                              top: (idx ~/ _difficulty.cols) * cellH,
                              width: cellW,
                              height: cellH,
                              child: DragTarget<int>(
                                onWillAcceptWithDetails: (d) => d.data == idx,
                                onAcceptWithDetails: (_) => _snapPiece(idx),
                                builder: (context, candidate, _) {
                                  final hovering = candidate.isNotEmpty;
                                  final hinted = _hintPiece == idx;
                                  return GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: () {
                                      if (_selectedPiece == idx) {
                                        _snapPiece(idx);
                                      } else if (_selectedPiece != null) {
                                        HapticFeedback.lightImpact();
                                      }
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      decoration: BoxDecoration(
                                        color: hovering
                                            ? const Color(
                                                0xFFFFD54F,
                                              ).withValues(alpha: 0.32)
                                            : hinted
                                            ? const Color(
                                                0xFF22C55E,
                                              ).withValues(alpha: 0.24)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPieceTray(
    List<int> remaining, {
    required bool dark,
    required bool horizontal,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: dark
            ? Colors.black.withValues(alpha: 0.34)
            : const Color(0x528A4B16),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? 0.14 : 0.28),
          width: 1.5,
        ),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GridView.builder(
          scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
          physics: const BouncingScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: horizontal ? 2 : 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.15,
          ),
          itemCount: remaining.length,
          itemBuilder: (context, i) {
            final idx = remaining[i];
            final r = idx ~/ _difficulty.cols;
            final c = idx % _difficulty.cols;
            final edges = _edges.edgesFor(r, c);
            final selected = _selectedPiece == idx;
            const thumbCellW = 58.0;
            const thumbCellH = 44.0;
            const thumbPadX = thumbCellW * jigsawTabRatio * 1.15;
            const thumbPadY = thumbCellH * jigsawTabRatio * 1.15;

            final pieceWidget = _InterlockingPieceGraphic(
              assetPath: _scene.assetPath,
              cols: _difficulty.cols,
              rows: _difficulty.rows,
              row: r,
              col: c,
              edges: edges,
              cellW: thumbCellW,
              cellH: thumbCellH,
              padX: thumbPadX,
              padY: thumbPadY,
              showBevel: true,
              elevated: true,
            );

            return Draggable<int>(
              key: ValueKey('jigsaw-piece-$idx'),
              data: idx,
              onDragStarted: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedPiece = idx);
              },
              feedback: Material(
                type: MaterialType.transparency,
                child: Transform.scale(scale: 1.38, child: pieceWidget),
              ),
              childWhenDragging: Opacity(opacity: 0.25, child: pieceWidget),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                    () => _selectedPiece = _selectedPiece == idx ? null : idx,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFD54F).withValues(alpha: 0.34)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: selected
                        ? Border.all(
                            color: const Color(0xFFFFD54F),
                            width: 2.5,
                          )
                        : null,
                  ),
                  child: Center(
                    child: FittedBox(fit: BoxFit.contain, child: pieceWidget),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Renders a single real interlocking jigsaw piece sliced directly out of
/// [assetPath] using exact cubic-Bezier clipping + glossy bevel rim!
class _InterlockingPieceGraphic extends StatelessWidget {
  const _InterlockingPieceGraphic({
    required this.assetPath,
    required this.cols,
    required this.rows,
    required this.row,
    required this.col,
    required this.edges,
    required this.cellW,
    required this.cellH,
    required this.padX,
    required this.padY,
    this.showBevel = true,
    this.elevated = false,
  });

  final String assetPath;
  final int cols;
  final int rows;
  final int row;
  final int col;
  final JigsawPieceEdges edges;
  final double cellW;
  final double cellH;
  final double padX;
  final double padY;
  final bool showBevel;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final totalW = cellW + padX * 2;
    final totalH = cellH + padY * 2;
    final cellRect = Rect.fromLTWH(padX, padY, cellW, cellH);
    final fullBoardW = cellW * cols;
    final fullBoardH = cellH * rows;

    return SizedBox(
      width: totalW,
      height: totalH,
      child: Stack(
        children: [
          if (elevated)
            Positioned.fill(
              child: CustomPaint(
                painter: _PieceShadowPainter(cellRect: cellRect, edges: edges),
              ),
            ),
          Positioned.fill(
            child: ClipPath(
              clipper: _JigsawPieceClipper(cellRect: cellRect, edges: edges),
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: fullBoardW,
                maxWidth: fullBoardW,
                minHeight: fullBoardH,
                maxHeight: fullBoardH,
                child: Transform.translate(
                  offset: Offset(-col * cellW + padX, -row * cellH + padY),
                  child: SizedBox(
                    width: fullBoardW,
                    height: fullBoardH,
                    child: Image.asset(
                      assetPath,
                      fit: BoxFit.cover,
                      cacheWidth: 960,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFF93C5FD)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showBevel)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PieceBevelPainter(cellRect: cellRect, edges: edges),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _JigsawPieceClipper extends CustomClipper<Path> {
  const _JigsawPieceClipper({required this.cellRect, required this.edges});

  final Rect cellRect;
  final JigsawPieceEdges edges;

  @override
  Path getClip(Size size) =>
      buildJigsawPiecePath(cellRect: cellRect, edges: edges);

  @override
  bool shouldReclip(covariant _JigsawPieceClipper old) =>
      old.cellRect != cellRect ||
      old.edges.top != edges.top ||
      old.edges.right != edges.right ||
      old.edges.bottom != edges.bottom ||
      old.edges.left != edges.left;
}

class _PieceShadowPainter extends CustomPainter {
  const _PieceShadowPainter({required this.cellRect, required this.edges});

  final Rect cellRect;
  final JigsawPieceEdges edges;

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildJigsawPiecePath(cellRect: cellRect, edges: edges);
    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawPath(
      path,
      Paint()..color = const Color(0x45000000),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PieceShadowPainter old) =>
      old.cellRect != cellRect || old.edges != edges;
}

class _PieceBevelPainter extends CustomPainter {
  const _PieceBevelPainter({required this.cellRect, required this.edges});

  final Rect cellRect;
  final JigsawPieceEdges edges;

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildJigsawPiecePath(cellRect: cellRect, edges: edges);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.72),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _PieceBevelPainter old) =>
      old.cellRect != cellRect || old.edges != edges;
}

class _BoardCutlinesPainter extends CustomPainter {
  const _BoardCutlinesPainter({
    required this.cols,
    required this.rows,
    required this.edges,
    required this.placed,
    required this.hintPiece,
    required this.dark,
  });

  final int cols;
  final int rows;
  final JigsawEdgeGrid edges;
  final Set<int> placed;
  final int? hintPiece;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = dark
          ? Colors.white.withValues(alpha: 0.26)
          : const Color(0xFF475569).withValues(alpha: 0.42);

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final idx = r * cols + c;
        final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
        final path = buildJigsawPiecePath(
          cellRect: rect,
          edges: edges.edgesFor(r, c),
        );
        canvas.drawPath(path, linePaint);
        if (hintPiece == idx) {
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.2
              ..color = const Color(0xFF22C55E),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardCutlinesPainter old) =>
      old.placed.length != placed.length ||
      old.hintPiece != hintPiece ||
      old.dark != dark;
}

/// Giant glossy 3D colored jigsaw piece button for the difficulty selector
/// (matches Screenshot 2: 6 green, 12 blue, 20 orange, 35 pink + star badge!).
class _DifficultyJigsawButton extends StatelessWidget {
  const _DifficultyJigsawButton({
    super.key,
    required this.difficulty,
    required this.arabic,
    required this.earnedStar,
    required this.dark,
    required this.onTap,
  });

  final JigsawDifficulty difficulty;
  final bool arabic;
  final bool earnedStar;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const pieceSize = 112.0;
    return Pressable(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: pieceSize,
            height: pieceSize,
            child: CustomPaint(
              painter: _Colored3DJigsawBadgePainter(color: difficulty.color),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, right: 6),
                  child: Text(
                    difficulty.countLabel(arabic),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Color(0x55000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 88,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF2D231C) : const Color(0xFFFFFDF8),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: dark
                    ? const Color(0xFF5C4738)
                    : const Color(0xFFF3E2C8),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x282B1606),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  difficulty.label(arabic),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: dark
                        ? const Color(0xFFFFF4E6)
                        : const Color(0xFF2B2118),
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  earnedStar ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 22,
                  color: earnedStar
                      ? const Color(0xFFFFB300)
                      : (dark
                            ? const Color(0xFF9C846E)
                            : const Color(0xFFC7995B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Colored3DJigsawBadgePainter extends CustomPainter {
  const _Colored3DJigsawBadgePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final core = Rect.fromLTWH(
      size.width * 0.14,
      size.height * 0.22,
      size.width * 0.68,
      size.height * 0.68,
    );
    // Classic iconic jigsaw piece silhouette: top tab, right tab, bottom flat, left blank
    const edges = JigsawPieceEdges(top: 1, right: 1, bottom: 0, left: -1);
    final path = buildJigsawPiecePath(cellRect: core, edges: edges);

    // 3D bottom extruded lip
    canvas.save();
    canvas.translate(0, 5.5);
    canvas.drawPath(
      path,
      Paint()..color = Color.lerp(color, Colors.black, 0.35)!,
    );
    canvas.restore();

    // Glossy 3D body gradient
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.24)!,
            color,
            Color.lerp(color, Colors.black, 0.16)!,
          ],
        ).createShader(Offset.zero & size),
    );

    // Specular rim highlight
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _Colored3DJigsawBadgePainter old) =>
      old.color != color;
}

class _CreamTitlePill extends StatelessWidget {
  const _CreamTitlePill({
    required this.text,
    required this.dark,
    this.fontSize = 18,
  });

  final String text;
  final bool dark;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: dark ? const Color(0xE82D221B) : const Color(0xF5FFFDF8),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: dark ? const Color(0xFF5C4738) : Colors.white,
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x282B1606),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: dark ? const Color(0xFFFFF4E6) : const Color(0xFF1F3B5C),
        ),
      ),
    );
  }
}

class _WoodCircleButton extends StatelessWidget {
  const _WoodCircleButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Colors.white, 0.28)!,
              color,
              Color.lerp(color, Colors.black, 0.20)!,
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.2),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(color, Colors.black, 0.35)!,
              blurRadius: 0,
              offset: const Offset(0, 3.5),
            ),
            const BoxShadow(
              color: Color(0x2E000000),
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Paints a warm sunlit honey-oak wooden desk (or rich dark walnut in Dark Mode)
/// with horizontal plank seams, subtle wood grain, and soft golden morning light.
class _WoodenDeskPainter extends CustomPainter {
  const _WoodenDeskPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Base wood warmth gradient
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF3A291F), Color(0xFF2A1D16), Color(0xFF201510)]
              : const [Color(0xFFF6CB86), Color(0xFFE7AE62), Color(0xFFD69546)],
        ).createShader(Offset.zero & size),
    );

    // Horizontal wood planks
    const plankCount = 7;
    final plankH = h / plankCount;
    final seamDark = Paint()
      ..color = (dark ? Colors.black : const Color(0xFF8C4F16))
          .withValues(alpha: dark ? 0.36 : 0.22)
      ..strokeWidth = 2.0;
    final seamLight = Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.05 : 0.24)
      ..strokeWidth = 1.4;
    final grainPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = (dark ? const Color(0xFF1A100A) : const Color(0xFFB36D25))
          .withValues(alpha: dark ? 0.24 : 0.12);

    for (var i = 0; i < plankCount; i++) {
      final y = i * plankH;
      if (i > 0) {
        canvas.drawLine(Offset(0, y), Offset(w, y), seamDark);
        canvas.drawLine(Offset(0, y + 2), Offset(w, y + 2), seamLight);
      }
      // Subtle wavy wood grain lines inside each plank
      for (var g = 0; g < 3; g++) {
        final gy = y + plankH * (0.24 + g * 0.26);
        final path = Path()..moveTo(0, gy);
        for (var x = 0.0; x <= w; x += 60) {
          path.lineTo(x, gy + math.sin(x * 0.012 + i * 2.1 + g) * 3.5);
        }
        canvas.drawPath(path, grainPaint);
      }
    }

    // Soft warm sunlit window beam from top-left (no heavy blur!)
    final sunRect = Rect.fromCircle(
      center: Offset(w * 0.22, h * 0.14),
      radius: math.max(w, h) * 0.62,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.55, -0.72),
          radius: 0.95,
          colors: [
            const Color(0xFFFFF6D6).withValues(alpha: dark ? 0.08 : 0.28),
            Colors.transparent,
          ],
        ).createShader(sunRect),
    );
  }

  @override
  bool shouldRepaint(covariant _WoodenDeskPainter old) => old.dark != dark;
}
