import 'dart:math' as math;
import 'dart:ui';

import '../../../../core/storage/storage.dart';

/// Four kid-friendly difficulty tiers matching the colored 3D jigsaw picker.
enum JigsawDifficulty {
  easy(
    id: 'easy',
    cols: 3,
    rows: 2,
    countAr: '٦',
    labelAr: 'سهل',
    labelEn: 'Easy',
    color: Color(0xFF53B81D),
  ),
  medium(
    id: 'medium',
    cols: 4,
    rows: 3,
    countAr: '١٢',
    labelAr: 'متوسط',
    labelEn: 'Medium',
    color: Color(0xFF1E7CF0),
  ),
  hard(
    id: 'hard',
    cols: 5,
    rows: 4,
    countAr: '٢٠',
    labelAr: 'صعب',
    labelEn: 'Hard',
    color: Color(0xFFF38B12),
  ),
  champion(
    id: 'champion',
    cols: 7,
    rows: 5,
    countAr: '٣٥',
    labelAr: 'بطل',
    labelEn: 'Hero',
    color: Color(0xFFE03E78),
  );

  const JigsawDifficulty({
    required this.id,
    required this.cols,
    required this.rows,
    required this.countAr,
    required this.labelAr,
    required this.labelEn,
    required this.color,
  });

  final String id;
  final int cols;
  final int rows;
  final String countAr;
  final String labelAr;
  final String labelEn;
  final Color color;

  int get total => cols * rows;
  String countLabel(bool arabic) => arabic ? countAr : '$total';
  String label(bool arabic) => arabic ? labelAr : labelEn;
}

class JigsawScene {
  const JigsawScene({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.emoji,
    required this.assetPath,
    required this.accent,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String emoji;
  final String assetPath;
  final Color accent;

  String title(bool arabic) => arabic ? titleAr : titleEn;
}

const jigsawScenes = <JigsawScene>[
  JigsawScene(
    id: 'fish',
    titleAr: 'السمكة الملوّنة',
    titleEn: 'Colorful Reef Fish',
    emoji: '🐠',
    assetPath: 'assets/jigsaw/fish.jpg',
    accent: Color(0xFF0EA5E9),
  ),
  JigsawScene(
    id: 'safari',
    titleAr: 'أسد الغابة اللطيف',
    titleEn: 'Sunny Safari',
    emoji: '🦁',
    assetPath: 'assets/jigsaw/safari.jpg',
    accent: Color(0xFFF59E0B),
  ),
  JigsawScene(
    id: 'space',
    titleAr: 'مغامرة الفضاء',
    titleEn: 'Space Adventure',
    emoji: '🚀',
    assetPath: 'assets/jigsaw/space.jpg',
    accent: Color(0xFF7C3AED),
  ),
  JigsawScene(
    id: 'farm',
    titleAr: 'مزرعة السعادة',
    titleEn: 'Happy Farm',
    emoji: '🐑',
    assetPath: 'assets/jigsaw/farm.jpg',
    accent: Color(0xFF22C55E),
  ),
  JigsawScene(
    id: 'dino',
    titleAr: 'وادي الديناصورات',
    titleEn: 'Dino Valley',
    emoji: '🦕',
    assetPath: 'assets/jigsaw/dino.jpg',
    accent: Color(0xFF10B981),
  ),
  JigsawScene(
    id: 'castle',
    titleAr: 'قصر الأحلام',
    titleEn: 'Dream Castle',
    emoji: '🏰',
    assetPath: 'assets/jigsaw/castle.jpg',
    accent: Color(0xFFEC4899),
  ),
];

/// Edge tab signs for a single jigsaw piece:
/// `+1` = outward tab, `-1` = inward blank, `0` = straight outer border.
class JigsawPieceEdges {
  const JigsawPieceEdges({
    required this.top,
    required this.right,
    required this.bottom,
    required this.left,
  });

  final int top;
  final int right;
  final int bottom;
  final int left;
}

/// Deterministic interlocking grid of piece edges so every adjacent pair of
/// pieces fits together with exact mathematical symmetry.
class JigsawEdgeGrid {
  JigsawEdgeGrid({required this.cols, required this.rows, int seed = 7}) {
    final rng = math.Random(seed + cols * 31 + rows * 17);
    // Horizontal interior edges: (rows - 1) x cols
    _hEdges = [
      for (var r = 0; r < rows - 1; r++)
        [for (var c = 0; c < cols; c++) rng.nextBool() ? 1 : -1],
    ];
    // Vertical interior edges: rows x (cols - 1)
    _vEdges = [
      for (var r = 0; r < rows; r++)
        [for (var c = 0; c < cols - 1; c++) rng.nextBool() ? 1 : -1],
    ];
  }

  final int cols;
  final int rows;
  late final List<List<int>> _hEdges;
  late final List<List<int>> _vEdges;

  JigsawPieceEdges edgesFor(int row, int col) {
    final top = row == 0 ? 0 : -_hEdges[row - 1][col];
    final bottom = row == rows - 1 ? 0 : _hEdges[row][col];
    final left = col == 0 ? 0 : -_vEdges[row][col - 1];
    final right = col == cols - 1 ? 0 : _vEdges[row][col];
    return JigsawPieceEdges(top: top, right: right, bottom: bottom, left: left);
  }
}

/// Relative tab depth as a fraction of the cell edge length.
const jigsawTabRatio = 0.23;

/// Builds a true interlocking jigsaw piece [Path] whose core cell occupies
/// [cellRect] and whose outward tabs protrude up to `jigsawTabRatio * edgeLen`.
/// Adjacent pieces share identical reversed cubic-Bezier curves so they fit
/// seamlessly with zero gap or overlap.
Path buildJigsawPiecePath({
  required Rect cellRect,
  required JigsawPieceEdges edges,
}) {
  final tl = cellRect.topLeft;
  final tr = cellRect.topRight;
  final br = cellRect.bottomRight;
  final bl = cellRect.bottomLeft;

  final path = Path()..moveTo(tl.dx, tl.dy);
  _addJigsawEdge(path, tl, tr, edges.top);
  _addJigsawEdge(path, tr, br, edges.right);
  _addJigsawEdge(path, br, bl, edges.bottom);
  _addJigsawEdge(path, bl, tl, edges.left);
  path.close();
  return path;
}

void _addJigsawEdge(Path path, Offset a, Offset b, int sign) {
  if (sign == 0) {
    path.lineTo(b.dx, b.dy);
    return;
  }
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len <= 0.0001) {
    path.lineTo(b.dx, b.dy);
    return;
  }
  // Unit tangent along A -> B
  final ux = dx / len;
  final uy = dy / len;
  // Outward unit normal (for clockwise rectangle traversal TL->TR->BR->BL,
  // outward is left-hand normal: (uy, -ux)).
  final nx = uy * sign;
  final ny = -ux * sign;
  final h = len * jigsawTabRatio;

  Offset pt(double t, double d) => Offset(
    a.dx + ux * (len * t) + nx * (h * d),
    a.dy + uy * (len * t) + ny * (h * d),
  );

  // Symmetric rounded mushroom-knob jigsaw curve (100% identical when reversed!)
  final s1 = pt(0.36, 0.0);
  final c1 = pt(0.44, 0.0);
  final c2 = pt(0.33, 0.98);
  final apex = pt(0.50, 0.98);
  final c3 = pt(0.67, 0.98);
  final c4 = pt(0.56, 0.0);
  final s2 = pt(0.64, 0.0);

  path.lineTo(s1.dx, s1.dy);
  path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, apex.dx, apex.dy);
  path.cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, s2.dx, s2.dy);
  path.lineTo(b.dx, b.dy);
}

// ---------------------------------------------------------------------------
// Star Progress Persistence (per scene & difficulty)
// ---------------------------------------------------------------------------

String jigsawStarKey(String sceneId, JigsawDifficulty difficulty) =>
    '$sceneId:${difficulty.id}';

Set<String> readJigsawStars() {
  if (!Storage.isReady) return <String>{};
  final raw = Storage.read(StorageKeys.jigsawStars);
  if (raw is List) {
    return raw.map((e) => '$e').toSet();
  }
  return <String>{};
}

Future<Set<String>> recordJigsawStar(
  String sceneId,
  JigsawDifficulty difficulty,
) async {
  final current = readJigsawStars()..add(jigsawStarKey(sceneId, difficulty));
  if (Storage.isReady) {
    await Storage.write(StorageKeys.jigsawStars, current.toList());
  }
  return current;
}
