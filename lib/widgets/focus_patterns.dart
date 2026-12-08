import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/board_theme.dart';

/// 0~6개월 시각 자극 패턴 8종.
enum FocusPattern {
  concentric('동심원'),
  checker('체커보드'),
  spiral('소용돌이'),
  droplets('물방울'),
  stars('별'),
  hearts('하트'),
  bear('곰돌이'),
  zigzag('지그재그');

  const FocusPattern(this.label);

  final String label;

  static const List<FocusPattern> all = FocusPattern.values;
}

/// 검은 바탕에 흰 고대비 패턴을 그린다.
/// [accent]가 켜지면(3~6개월) 빨강·노랑 포인트가 가운데에 얹힌다.
class FocusPatternPainter extends CustomPainter {
  final FocusPattern pattern;
  final bool accent;

  const FocusPatternPainter({required this.pattern, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF12100F);
    canvas.drawRect(Offset.zero & size, bg);

    final white = Paint()..color = Colors.white;
    final whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);

    switch (pattern) {
      case FocusPattern.concentric:
        for (var i = 8; i >= 0; i--) {
          final r = s * 0.06 * (i + 1);
          whiteStroke.strokeWidth = s * 0.045;
          if (i.isEven) canvas.drawCircle(c, r, whiteStroke);
        }
        break;
      case FocusPattern.checker:
        const cols = 6;
        final cellW = size.width / cols;
        final rows = (size.height / cellW).ceil();
        for (var y = 0; y < rows; y++) {
          for (var x = 0; x < cols; x++) {
            if ((x + y).isEven) {
              canvas.drawRect(
                Rect.fromLTWH(x * cellW, y * cellW, cellW, cellW),
                white,
              );
            }
          }
        }
        break;
      case FocusPattern.spiral:
        final path = Path();
        const turns = 6.0;
        final maxR = s * 0.46;
        for (var t = 0.0; t <= turns * 2 * math.pi; t += 0.08) {
          final r = maxR * t / (turns * 2 * math.pi);
          final p = Offset(c.dx + r * math.cos(t), c.dy + r * math.sin(t));
          if (t == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        whiteStroke.strokeWidth = s * 0.05;
        canvas.drawPath(path, whiteStroke);
        break;
      case FocusPattern.droplets:
        whiteStroke.strokeWidth = s * 0.035;
        final cellW = size.width / 4;
        final cellH = size.height / 6;
        for (var row = 0; row < 6; row++) {
          for (var col = 0; col < 4; col++) {
            final flip = (row + col).isEven;
            final center = Offset((col + 0.5) * cellW, (row + 0.5) * cellH);
            final r = math.min(cellW, cellH) * 0.22;
            final drop = Path()
              ..addOval(Rect.fromCircle(center: center, radius: r));
            final tip = flip ? -1.0 : 1.0;
            drop.moveTo(center.dx - r * 0.7, center.dy + tip * r * 0.2);
            drop.lineTo(center.dx, center.dy + tip * r * 2.0);
            drop.lineTo(center.dx + r * 0.7, center.dy + tip * r * 0.2);
            drop.close();
            canvas.drawPath(drop, white);
          }
        }
        break;
      case FocusPattern.stars:
        const cols = 3;
        const rows = 4;
        for (var row = 0; row < rows; row++) {
          for (var col = 0; col < cols; col++) {
            final offset = (row.isEven ? 0.0 : size.width / (cols * 2));
            final center = Offset(
              offset + (col + 0.5) * size.width / cols,
              (row + 0.5) * size.height / rows,
            );
            final r = s * ((row + col).isEven ? 0.085 : 0.06);
            canvas.drawPath(_starPath(center, r), white);
          }
        }
        break;
      case FocusPattern.hearts:
        const cols = 3;
        const rows = 4;
        for (var row = 0; row < rows; row++) {
          for (var col = 0; col < cols; col++) {
            final center = Offset(
              (col + 0.5) * size.width / cols,
              (row + 0.5) * size.height / rows,
            );
            final r = s * ((row + col).isEven ? 0.085 : 0.06);
            canvas.drawPath(_heartPath(center, r), white);
          }
        }
        break;
      case FocusPattern.bear:
        final headR = s * 0.30;
        canvas.drawCircle(
            c.translate(-headR * 0.78, -headR * 0.72), headR * 0.42, white);
        canvas.drawCircle(
            c.translate(headR * 0.78, -headR * 0.72), headR * 0.42, white);
        canvas.drawCircle(c, headR, white);
        final black = Paint()..color = const Color(0xFF12100F);
        canvas.drawCircle(
            c.translate(-headR * 0.34, -headR * 0.08), headR * 0.11, black);
        canvas.drawCircle(
            c.translate(headR * 0.34, -headR * 0.08), headR * 0.11, black);
        canvas.drawOval(
          Rect.fromCenter(
            center: c.translate(0, headR * 0.28),
            width: headR * 0.62,
            height: headR * 0.46,
          ),
          Paint()..color = const Color(0xFF12100F),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: c.translate(0, headR * 0.20),
            width: headR * 0.30,
            height: headR * 0.20,
          ),
          Paint()..color = const Color(0xFF12100F),
        );
        whiteStroke.strokeWidth = s * 0.018;
        canvas.drawArc(
          Rect.fromCenter(
              center: c.translate(0, headR * 0.30),
              width: headR * 0.5,
              height: headR * 0.34),
          0.4,
          math.pi - 0.8,
          false,
          whiteStroke,
        );
        break;
      case FocusPattern.zigzag:
        whiteStroke.strokeWidth = s * 0.045;
        final bandH = size.height / 8;
        for (var band = 0; band < 8; band++) {
          final path = Path();
          final y = (band + 0.5) * bandH;
          path.moveTo(0, y);
          var down = true;
          for (var x = 0.0; x <= size.width; x += size.width / 8) {
            path.lineTo(x, y + (down ? bandH * 0.28 : -bandH * 0.28));
            down = !down;
          }
          canvas.drawPath(path, whiteStroke);
        }
        break;
    }

    if (accent) {
      final accentColor =
          pattern == FocusPattern.stars || pattern == FocusPattern.hearts
              ? BoardColors.red
              : BoardColors.yellow;
      canvas.drawCircle(c, s * 0.09, Paint()..color = accentColor);
      canvas.drawCircle(
        c,
        s * 0.14,
        Paint()
          ..color = BoardColors.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.018,
      );
    }
  }

  Path _starPath(Offset center, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  Path _heartPath(Offset center, double r) {
    final path = Path();
    path.moveTo(center.dx, center.dy + r * 0.9);
    path.cubicTo(
      center.dx - r * 1.4,
      center.dy - r * 0.1,
      center.dx - r * 0.6,
      center.dy - r * 1.05,
      center.dx,
      center.dy - r * 0.35,
    );
    path.cubicTo(
      center.dx + r * 0.6,
      center.dy - r * 1.05,
      center.dx + r * 1.4,
      center.dy - r * 0.1,
      center.dx,
      center.dy + r * 0.9,
    );
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant FocusPatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern || oldDelegate.accent != accent;
}
