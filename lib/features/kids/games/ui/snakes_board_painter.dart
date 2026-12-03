import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/snakes_game.dart';

/// Clean cream board: thin ladders/snakes, numbers drawn on top in each corner.
class SnakesBoardPainter extends CustomPainter {
  SnakesBoardPainter({required this.cell, required this.tokenT});

  final int cell;
  final double tokenT;

  static const _cream = Color(0xFFFFFBF5);
  static const _peach = Color(0xFFFFE6CC);
  static const _number = Color(0xFFB85A1A);
  static const _border = Color(0xFF222222);
  static const _wood = Color(0xFFC48A55);
  static const _woodDark = Color(0xFF7A4E2D);
  static const _grid = Color(0x33B85A1A);

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final rect = origin & Size.square(side);
    final step = side / snakesColumns;
    final radius = Radius.circular(side * 0.028);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = _cream,
    );

    // Checkerboard only — numbers come last so they stay readable.
    for (var row = 0; row < snakesColumns; row++) {
      for (var col = 0; col < snakesColumns; col++) {
        final cellRect = Rect.fromLTWH(
          origin.dx + col * step,
          origin.dy + row * step,
          step,
          step,
        );
        final light = (row + col).isEven;
        canvas.drawRect(cellRect, Paint()..color = light ? _cream : _peach);
        canvas.drawRect(
          cellRect,
          Paint()
            ..color = _grid
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6,
        );
      }
    }

    // Ladders first, then snakes — both thin.
    var ladderIndex = 0;
    for (final e in snakesLadders.entries) {
      _drawLadder(canvas, origin, side, e.key, e.value, ladderIndex++);
    }
    var snakeIndex = 0;
    for (final e in snakesSnakes.entries) {
      _drawSnake(
        canvas,
        origin,
        side,
        e.key,
        e.value,
        Color(snakesSnakePalette[snakeIndex % snakesSnakePalette.length]),
        snakeIndex,
      );
      snakeIndex++;
    }

    // Numbers on top, tucked in the start corner of every cell.
    for (var row = 0; row < snakesColumns; row++) {
      for (var col = 0; col < snakesColumns; col++) {
        final number = _numberAt(row, col);
        final cellRect = Rect.fromLTWH(
          origin.dx + col * step,
          origin.dy + row * step,
          step,
          step,
        );
        _drawNumber(canvas, cellRect, number, step);
        if (number == 100) {
          _drawStar(
            canvas,
            Offset(cellRect.center.dx, cellRect.bottom - step * 0.28),
            step * 0.14,
          );
        }
      }
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(0.5), radius),
      Paint()
        ..color = _border
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.2, side * 0.01),
    );

    _drawToken(canvas, origin, side, cell);
  }

  int _numberAt(int visualRowFromTop, int col) {
    final rowFromBottom = snakesColumns - 1 - visualRowFromTop;
    final inRow = rowFromBottom.isEven ? col : snakesColumns - 1 - col;
    return rowFromBottom * snakesColumns + inRow + 1;
  }

  Offset _center(Offset origin, double side, int cell) {
    final (nx, ny) = SnakesBoard.cellCenterNorm(cell);
    return Offset(origin.dx + nx * side, origin.dy + ny * side);
  }

  void _drawNumber(Canvas canvas, Rect cellRect, int number, double step) {
    final fontSize = (step * 0.28).clamp(8.0, 13.0);
    final tp = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          color: _number,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pad = step * 0.08;
    final bubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        cellRect.left + pad,
        cellRect.top + pad,
        tp.width + pad * 1.2,
        tp.height + pad * 0.6,
      ),
      Radius.circular(pad),
    );
    canvas.drawRRect(bubble, Paint()..color = const Color(0xEEFFFFFF));
    tp.paint(
      canvas,
      Offset(cellRect.left + pad * 1.35, cellRect.top + pad * 1.1),
    );
  }

  void _drawLadder(
    Canvas canvas,
    Offset origin,
    double side,
    int from,
    int to,
    int index,
  ) {
    final a = _center(origin, side, from);
    final b = _center(origin, side, to);
    final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final normal = Offset(-math.sin(angle), math.cos(angle));
    final half = side / snakesColumns * 0.09;
    final leftA = a + normal * half;
    final leftB = b + normal * half;
    final rightA = a - normal * half;
    final rightB = b - normal * half;

    final railW = side * 0.014;
    final outline = Paint()
      ..color = _woodDark
      ..strokeWidth = railW + 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final rail = Paint()
      ..color = _wood
      ..strokeWidth = railW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(leftA, leftB, outline);
    canvas.drawLine(rightA, rightB, outline);
    canvas.drawLine(leftA, leftB, rail);
    canvas.drawLine(rightA, rightB, rail);

    final rungs = 2 + (index % 2);
    for (var i = 1; i <= rungs; i++) {
      final t = i / (rungs + 1);
      final p = Offset.lerp(a, b, t)!;
      canvas.drawLine(p + normal * half, p - normal * half, outline);
      canvas.drawLine(p + normal * half, p - normal * half, rail);
    }
  }

  void _drawSnake(
    Canvas canvas,
    Offset origin,
    double side,
    int from,
    int to,
    Color color,
    int index,
  ) {
    final head = _center(origin, side, from);
    final tail = _center(origin, side, to);
    final dx = tail.dx - head.dx;
    final dy = tail.dy - head.dy;
    final len = math.sqrt(dx * dx + dy * dy).clamp(1.0, double.infinity);
    final px = -dy / len;
    final py = dx / len;
    // Gentle S-curve — alternate bend so neighbors don't stack.
    final bend = (index.isEven ? 1.0 : -1.0) * side / snakesColumns * 0.28;
    final c1 = Offset.lerp(head, tail, 0.33)! + Offset(px * bend, py * bend);
    final c2 =
        Offset.lerp(head, tail, 0.66)! -
        Offset(px * bend * 0.7, py * bend * 0.7);

    final path = Path()
      ..moveTo(head.dx, head.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, tail.dx, tail.dy);

    final bodyW = side / snakesColumns * 0.2;
    canvas.drawPath(
      path.shift(const Offset(1.2, 1.8)),
      Paint()
        ..color = const Color(0x28000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = bodyW
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF1A1A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = bodyW + 1.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = bodyW
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(color, Colors.white, 0.4)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = bodyW * 0.28
        ..strokeCap = StrokeCap.round,
    );

    final headR = side / snakesColumns * 0.16;
    canvas.drawCircle(
      head,
      headR + 0.8,
      Paint()..color = const Color(0xFF1A1A1A),
    );
    canvas.drawCircle(head, headR, Paint()..color = color);

    final eyeR = headR * 0.28;
    final along = Offset(-dx / len, -dy / len);
    for (final sign in [-1.0, 1.0]) {
      final eye =
          head + Offset(px, py) * (headR * 0.35 * sign) + along * (headR * 0.1);
      canvas.drawCircle(eye, eyeR, Paint()..color = Colors.white);
      canvas.drawCircle(
        eye,
        eyeR * 0.5,
        Paint()..color = const Color(0xFF1A1A1A),
      );
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFC107));
  }

  void _drawToken(Canvas canvas, Offset origin, double side, int cell) {
    final c = _center(origin, side, cell);
    final r = side / snakesColumns * 0.26;
    canvas.drawCircle(
      c.translate(1.2, 2),
      r,
      Paint()..color = const Color(0x44000000),
    );
    final shader = ui.Gradient.radial(
      c.translate(-r * 0.25, -r * 0.3),
      r * 1.15,
      const [Color(0xFF81D4FA), Color(0xFF1565C0), Color(0xFF0D47A1)],
      const [0.0, 0.55, 1.0],
    );
    canvas.drawCircle(c, r, Paint()..shader = shader);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF0D47A1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      c.translate(-r * 0.28, -r * 0.32),
      r * 0.2,
      Paint()..color = const Color(0xAAFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant SnakesBoardPainter oldDelegate) =>
      oldDelegate.cell != cell || oldDelegate.tokenT != tokenT;
}
