import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';

const _palette = <Color>[
  Color(0xFFF8C9C9), Color(0xFFF07171), Color(0xFFE23B3B), Color(0xFF9E1B1B),
  Color(0xFFFDE2EE), Color(0xFFFF8FBF), Color(0xFFFF4F93), Color(0xFFC2185B),
  Color(0xFFFFE0C2), Color(0xFFFFB067), Color(0xFFFF8A1E), Color(0xFFD35400),
  Color(0xFFFFF3C4), Color(0xFFFFE56A), Color(0xFFFFD23F), Color(0xFFE09A00),
  Color(0xFFE7F8C8), Color(0xFFB6E36A), Color(0xFF7CB342), Color(0xFF3E6B12),
  Color(0xFFD4F5E2), Color(0xFF7DDEA0), Color(0xFF3CB44B), Color(0xFF1B7A32),
  Color(0xFFD5F7F2), Color(0xFF73D6C6), Color(0xFF2BB5A0), Color(0xFF0E6E60),
  Color(0xFFD7F3FF), Color(0xFF7DD3F5), Color(0xFF29B6F6), Color(0xFF0277BD),
  Color(0xFFD6E6FA), Color(0xFF8FB4EE), Color(0xFF3A7BD5), Color(0xFF1A3F86),
  Color(0xFFE6DEFB), Color(0xFFB49AFA), Color(0xFF7A5AF8), Color(0xFF4527A0),
  Color(0xFFF6E3D4), Color(0xFFE0AC8C), Color(0xFFC68642), Color(0xFF8A5A3A),
  Color(0xFFF3E0C8), Color(0xFFD2A679), Color(0xFFA67C52), Color(0xFF5D3A1A),
  Color(0xFFFFFFFF), Color(0xFFD0D0D0), Color(0xFF7A7A7A), Color(0xFF2C2C2C),
];

const _blank = Color(0xFFFFFFFF);

void openAdamColoring(BuildContext context, {required String title}) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AdamColoringScreen(title: title)),
  );
}

/// A garden drawn as separate closed shapes. A tap fills one shape.
class AdamColoringScreen extends StatefulWidget {
  const AdamColoringScreen({super.key, required this.title});

  final String title;

  @override
  State<AdamColoringScreen> createState() => _AdamColoringScreenState();
}

class _AdamColoringScreenState extends State<AdamColoringScreen> {
  final Map<String, Color> _fills = {};
  final List<_Undo> _history = [];
  Color _color = const Color(0xFFE23B3B);
  var _erasing = false;

  String get _key => 'coloring_adam_${widget.title}';

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// Restore the user's last saved artwork for this screen, if any.
  void _restore() {
    try {
      final raw = Storage.read(_key);
      if (raw is! Map) return;
      raw.forEach((key, value) {
        if (key is String && value is num) {
          _fills[key] = Color(value.toInt());
        }
      });
    } catch (_) {
      // Ignore corrupt saved data; start from a blank canvas.
    }
  }

  /// Persist the user's last edit so it can be restored next time.
  Future<void> _persist() async {
    try {
      await Storage.write(_key, _fills.map((k, v) => MapEntry(k, v.toARGB32())));
    } catch (_) {
      // Storage may not be ready; saving is best-effort.
    }
  }

  void _paintPiece(String id) {
    final next = _erasing ? null : _color;
    final before = _fills[id];
    if (before == next) return;
    if (next == null) {
      _fills.remove(id);
    } else {
      _fills[id] = next;
    }
    _history.add(_Undo.one(id, before));
    if (_history.length > 40) _history.removeAt(0);
    HapticFeedback.selectionClick();
    setState(() {});
    _persist();
  }

  void _undo() {
    if (_history.isEmpty) return;
    final step = _history.removeLast();
    final snapshot = step.snapshot;
    if (snapshot != null) {
      _fills
        ..clear()
        ..addAll(snapshot);
    } else {
      final id = step.id;
      if (id == null) return;
      final before = step.before;
      if (before == null) {
        _fills.remove(id);
      } else {
        _fills[id] = before;
      }
    }
    setState(() {});
    _persist();
  }

  void _clear() {
    if (_fills.isEmpty) return;
    _history.add(_Undo.clear(_fills));
    _fills.clear();
    setState(() {});
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final ink = inkOf(context);
    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  _RoundTool(
                    icon: AppIcons.back,
                    label: copy.back,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          copy.colorCover,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: mutedInkOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _RoundTool(
                    icon: AppIcons.undo,
                    label: copy.t('تراجع', 'Undo'),
                    onTap: _history.isEmpty ? null : _undo,
                  ),
                  const SizedBox(width: 6),
                  _RoundTool(
                    icon: AppIcons.trash,
                    label: copy.delete,
                    onTap: _fills.isEmpty ? null : _clear,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final side = constraints.biggest.shortestSide;
                    return Center(
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: softShadowOf(context),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: GestureDetector(
                              onTapDown: (details) => _paintPiece(
                                _hit(_adamPieces, details.localPosition, side),
                              ),
                              child: CustomPaint(
                                painter: _AdamPainter(Map.of(_fills)),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Text(
              copy.colorWithFinger,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: mutedInkOf(context),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 168,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 6,
                ),
                itemCount: _palette.length,
                itemBuilder: (context, index) {
                  final color = _palette[index];
                  return _ToolDot(
                    selected: !_erasing && color == _color,
                    fill: color,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _color = color;
                        _erasing = false;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _EraserButton(
                  label: copy.eraser,
                  selected: _erasing,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _erasing = true);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _hit(List<_AdamPiece> pieces, Offset local, double side) {
  if (side <= 0) return 'sky';
  final point = Offset(local.dx / side * 1000, local.dy / side * 1000);
  for (final piece in pieces.reversed) {
    if (piece.path.contains(point)) return piece.id;
  }
  return 'sky';
}

class _Undo {
  _Undo.one(this.id, this.before) : snapshot = null;

  _Undo.clear(Map<String, Color> fills)
      : id = null,
        before = null,
        snapshot = Map.of(fills);

  final String? id;
  final Color? before;
  final Map<String, Color>? snapshot;
}

class _AdamPiece {
  const _AdamPiece(this.id, this.path);

  final String id;
  final Path path;
}

class _AdamPainter extends CustomPainter {
  const _AdamPainter(this.fills);

  final Map<String, Color> fills;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1000, size.height / 1000);
    final fill = Paint()..style = PaintingStyle.fill;
    for (final piece in _adamPieces) {
      fill.color = fills[piece.id] ?? _blank;
      canvas.drawPath(piece.path, fill);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1C1C1C);
    for (final piece in _adamPieces) {
      if (piece.id == 'sky') continue;
      canvas.drawPath(piece.path, stroke);
    }
    final stem = Paint()
      ..color = const Color(0xFF1C1C1C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final apple in const [Offset(168, 352), Offset(292, 368), Offset(236, 448)]) {
      canvas.drawLine(apple + const Offset(0, -14), apple + const Offset(2, -28), stem);
      final leaf = Path()
        ..moveTo(apple.dx + 2, apple.dy - 24)
        ..quadraticBezierTo(apple.dx + 16, apple.dy - 34, apple.dx + 10, apple.dy - 18)
        ..quadraticBezierTo(apple.dx + 4, apple.dy - 20, apple.dx + 2, apple.dy - 24);
      canvas.drawPath(leaf, stem);
    }
    final eye = Paint()..color = const Color(0xFF1C1C1C);
    canvas.drawCircle(const Offset(636, 746), 5, eye);
    canvas.drawCircle(const Offset(718, 692), 5, eye);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AdamPainter oldDelegate) =>
      oldDelegate.fills != fills;
}

final List<_AdamPiece> _adamPieces = _buildPieces();

List<_AdamPiece> _buildPieces() {
  Path oval(double cx, double cy, double rx, double ry) =>
      Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2));

  Path unite(Iterable<Path> paths) {
    var result = paths.first;
    for (final path in paths.skip(1)) {
      result = Path.combine(PathOperation.union, result, path);
    }
    return result;
  }

  Path wave(double base, double amp, double phase) {
    final path = Path();
    for (var x = 0; x <= 1000; x += 16) {
      final y = base +
          amp * _sin(x / 1000 * _tau + phase) +
          16 * _sin(x / 500 * _tau);
      if (x == 0) {
        path.moveTo(0, y);
      } else {
        path.lineTo(x.toDouble(), y);
      }
    }
    path
      ..lineTo(1000, 1000)
      ..lineTo(0, 1000)
      ..close();
    return path;
  }

  Path legs(List<double> xs, double top, double bottom) {
    final path = Path();
    for (final x in xs) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - 10, top, x + 10, bottom),
          const Radius.circular(8),
        ),
      );
    }
    return path;
  }

  Path sun() {
    final path = Path();
    const points = 20;
    for (var i = 0; i < points; i++) {
      final angle = i / points * _tau - _tau / 4;
      final radius = i.isEven ? 64.0 : 96.0;
      final point = Offset(830 + _cos(angle) * radius, 145 + _sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  Path flowerPetals(double cx, double cy) {
    final petals = <Path>[];
    const count = 6;
    for (var i = 0; i < count; i++) {
      final angle = i / count * _tau - _tau / 4;
      petals.add(oval(cx + _cos(angle) * 20, cy + _sin(angle) * 20, 15, 15));
    }
    return unite(petals);
  }

  Path flowerStem(double cx, double cy) {
    return unite([
      Path()..addRect(Rect.fromCenter(center: Offset(cx, cy + 42), width: 8, height: 78)),
      Path()
        ..moveTo(cx, cy + 36)
        ..lineTo(cx - 34, cy + 18)
        ..lineTo(cx - 8, cy + 48)
        ..close(),
      Path()
        ..moveTo(cx, cy + 44)
        ..lineTo(cx + 32, cy + 24)
        ..lineTo(cx + 6, cy + 56)
        ..close(),
    ]);
  }

  final bird = unite([
    oval(470, 780, 36, 18),
    oval(545, 790, 70, 36),
    oval(625, 752, 32, 30),
    legs([530, 590], 800, 868),
  ]);

  final goat = unite([
    oval(860, 785, 115, 52),
    Path()
      ..moveTo(760, 770)
      ..lineTo(730, 720)
      ..lineTo(760, 700)
      ..lineTo(800, 760)
      ..close(),
    oval(730, 700, 42, 34),
    oval(685, 715, 24, 16),
    Path()
      ..moveTo(700, 690)
      ..lineTo(660, 670)
      ..lineTo(690, 710)
      ..close(),
    oval(970, 755, 20, 14),
    legs([800, 850, 910, 960], 800, 878),
  ]);

  final horns = Path()
    ..moveTo(700, 678)
    ..lineTo(678, 620)
    ..lineTo(720, 672)
    ..close()
    ..moveTo(724, 674)
    ..lineTo(748, 618)
    ..lineTo(736, 678)
    ..close();

  return [
    _AdamPiece('sky', Path()..addRect(const Rect.fromLTWH(0, 0, 1000, 1000))),
    _AdamPiece('sun', sun()),
    _AdamPiece(
      'cloud',
      unite([
        oval(180, 160, 70, 42),
        oval(250, 130, 86, 50),
        oval(320, 162, 64, 38),
      ]),
    ),
    _AdamPiece('hill', wave(480, 60, 0.2)),
    _AdamPiece('grass', wave(670, 34, 1.1)),
    _AdamPiece(
      'trunk',
      Path()
        ..moveTo(160, 870)
        ..lineTo(190, 500)
        ..lineTo(230, 455)
        ..lineTo(270, 500)
        ..lineTo(300, 870)
        ..close(),
    ),
    _AdamPiece(
      'crown',
      unite([
        oval(150, 400, 95, 78),
        oval(230, 340, 120, 95),
        oval(310, 395, 90, 74),
        oval(220, 450, 100, 70),
        oval(250, 390, 70, 60),
      ]),
    ),
    _AdamPiece('appleA', oval(168, 352, 18, 18)),
    _AdamPiece('appleB', oval(292, 368, 16, 16)),
    _AdamPiece('appleC', oval(236, 448, 17, 17)),
    _AdamPiece('rock', oval(390, 845, 100, 42)),
    _AdamPiece('bird', bird),
    _AdamPiece('wing', oval(530, 798, 36, 16)),
    _AdamPiece(
      'beak',
      Path()
        ..moveTo(652, 746)
        ..lineTo(688, 758)
        ..lineTo(650, 770)
        ..close(),
    ),
    _AdamPiece('goat', goat),
    _AdamPiece('horns', horns),
    _AdamPiece('stemA', flowerStem(120, 900)),
    _AdamPiece('flowerA', flowerPetals(120, 900)),
    _AdamPiece('flowerACenter', oval(120, 900, 9, 9)),
    _AdamPiece('stemB', flowerStem(470, 930)),
    _AdamPiece('flowerB', flowerPetals(470, 930)),
    _AdamPiece('flowerBCenter', oval(470, 930, 9, 9)),
  ];
}

const _tau = 6.28318530718;

double _cos(double radians) => Offset.fromDirection(radians).dx;

double _sin(double radians) => Offset.fromDirection(radians).dy;

class _RoundTool extends StatelessWidget {
  const _RoundTool({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: cardColorOf(context),
            shape: BoxShape.circle,
            boxShadow: softShadowOf(context),
          ),
          child: Icon(
            icon,
            size: 20,
            color: enabled ? inkOf(context) : mutedInkOf(context),
          ),
        ),
      ),
    );
  }
}

class _ToolDot extends StatelessWidget {
  const _ToolDot({
    required this.selected,
    required this.onTap,
    required this.fill,
  });

  final bool selected;
  final VoidCallback onTap;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? inkOf(context) : const Color(0x33000000),
            width: selected ? 3 : 1.5,
          ),
          boxShadow: softShadowOf(context),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _EraserButton extends StatelessWidget {
  const _EraserButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF1F6F5B);
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? accent : accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.clear,
              size: 18,
              color: selected ? Colors.white : accent,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : accent,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
