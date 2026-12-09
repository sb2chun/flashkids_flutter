import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/board_theme.dart';

/// 까꿍 놀이에서 라운드마다 바뀌는 가림막.
enum PeekabooCoverKind { leaves, gift, curtain }

extension PeekabooCoverInfo on PeekabooCoverKind {
  String asset() => switch (this) {
        PeekabooCoverKind.leaves => 'assets/images/peekaboo/cover_bush.png',
        PeekabooCoverKind.gift => 'assets/images/peekaboo/cover_gift.png',
        PeekabooCoverKind.curtain => 'assets/images/peekaboo/cover_curtain.png',
      };
}

/// 까꿍 놀이 친구(동물·사물).
class PeekabooFriend {
  final String korName;
  final String engName;
  final String asset;
  final Color tint;

  const PeekabooFriend({
    required this.korName,
    required this.engName,
    required this.asset,
    required this.tint,
  });

  String name(bool isKor) => isKor ? korName : engName;

  static const List<PeekabooFriend> all = [
    PeekabooFriend(
      korName: '강아지',
      engName: 'Puppy',
      asset: 'assets/images/peekaboo/dog.png',
      tint: BoardColors.apricot,
    ),
    PeekabooFriend(
      korName: '고양이',
      engName: 'Kitty',
      asset: 'assets/images/peekaboo/cat.png',
      tint: BoardColors.peach,
    ),
    PeekabooFriend(
      korName: '병아리',
      engName: 'Chick',
      asset: 'assets/images/peekaboo/chick.png',
      tint: BoardColors.yellow,
    ),
    PeekabooFriend(
      korName: '토끼',
      engName: 'Bunny',
      asset: 'assets/images/peekaboo/rabbit.png',
      tint: BoardColors.lilac,
    ),
    PeekabooFriend(
      korName: '코끼리',
      engName: 'Elephant',
      asset: 'assets/images/peekaboo/elephant.png',
      tint: BoardColors.sky,
    ),
    PeekabooFriend(
      korName: '자동차',
      engName: 'Car',
      asset: 'assets/images/peekaboo/car.png',
      tint: BoardColors.mint,
    ),
  ];
}

/// 가림막 그림을 [open] 값에 맞춰 움직인다.
/// 덤불은 아래로 가라앉고, 선물 상자는 굴러가고, 커튼은 양옆으로 열린다.
class PeekabooCover extends StatelessWidget {
  final PeekabooCoverKind kind;
  final double open;

  const PeekabooCover({super.key, required this.kind, this.open = 0});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      kind.asset(),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );

    if (kind == PeekabooCoverKind.curtain) {
      final slide = open * 140;
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              clipper: const _HalfClipper(left: true),
              child: Transform.translate(
                offset: Offset(-slide, 0),
                child: image,
              ),
            ),
          ),
          Positioned.fill(
            child: ClipRect(
              clipper: const _HalfClipper(left: false),
              child: Transform.translate(
                offset: Offset(slide, 0),
                child: image,
              ),
            ),
          ),
        ],
      );
    }

    final fade = (1 - open * 1.15).clamp(0.0, 1.0);
    final isBush = kind == PeekabooCoverKind.leaves;
    return IgnorePointer(
      child: Opacity(
        opacity: fade,
        child: Transform.translate(
          offset: Offset(0, open * (isBush ? 140 : 190)),
          child: Transform.rotate(
            angle: isBush ? open * 0.04 : open * 0.18,
            child: Transform.scale(
              scale: 1 + open * 0.12,
              child: image,
            ),
          ),
        ),
      ),
    );
  }
}

class _HalfClipper extends CustomClipper<Rect> {
  final bool left;

  const _HalfClipper({required this.left});

  @override
  Rect getClip(Size size) => left
      ? Rect.fromLTWH(0, 0, size.width / 2, size.height)
      : Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height);

  @override
  bool shouldReclip(covariant _HalfClipper oldClipper) =>
      oldClipper.left != left;
}

/// 까꿍하며 튀어나올 때 터지는 반짝이.
class PeekabooBurstPainter extends CustomPainter {
  final double progress; // 0..1
  final Color tint;

  const PeekabooBurstPainter({required this.progress, required this.tint});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height * 0.42);
    final fade = math.pow(1 - progress, 0.6).toDouble();
    final palette = [
      BoardColors.orange,
      const Color(0xFFFFC93C),
      const Color(0xFF64C3F2),
      const Color(0xFF63CE8C),
      const Color(0xFFFF7FA8),
      tint,
    ];
    final halo = Paint()..color = Colors.white.withValues(alpha: fade * 0.75);
    for (var i = 0; i < 18; i++) {
      final angle = (i / 18) * math.pi * 2 + 0.3;
      final distance =
          (size.shortestSide * 0.3 + size.shortestSide * 0.22 * progress) *
              (0.75 + 0.25 * (i % 3));
      final pos = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance * 0.8);
      final r = size.shortestSide *
          0.022 *
          (0.7 + 0.5 * (i % 4)) *
          (1 - progress * 0.2);
      final paint = Paint()
        ..color = palette[i % palette.length].withValues(alpha: fade);
      canvas.drawCircle(pos, r * 1.9, halo);
      if (i % 3 == 0) {
        _star(canvas, pos, r * 1.6, paint);
      } else if (i % 3 == 1) {
        canvas.drawCircle(pos, r, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: pos, width: r * 1.9, height: r * 1.9),
            Radius.circular(r * 0.5),
          ),
          paint,
        );
      }
    }
  }

  void _star(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final outer = (i * 72 - 90) * math.pi / 180;
      final inner = outer + 36 * math.pi / 180;
      final p1 = center + Offset(math.cos(outer), math.sin(outer)) * radius;
      final p0 =
          center + Offset(math.cos(inner), math.sin(inner)) * radius * 0.45;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.lineTo(p0.dx, p0.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant PeekabooBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 달래기 소리 카드에 쓰는 작은 그림.
enum SoothingGlyph { shush, rain, musicBox, heartbeat }

class SoothingGlyphPainter extends CustomPainter {
  final SoothingGlyph kind;
  final Color color;

  const SoothingGlyphPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    switch (kind) {
      case SoothingGlyph.shush:
        // 부드러운 소용돌이 세 줄
        for (var i = 0; i < 3; i++) {
          final path = Path()
            ..moveTo(w * (0.14 + i * 0.03), h * (0.3 + i * 0.18))
            ..cubicTo(w * 0.42, h * (0.16 + i * 0.18), w * 0.6,
                h * (0.48 + i * 0.18), w * 0.86, h * (0.3 + i * 0.18));
          canvas.drawPath(path, stroke);
        }
        break;
      case SoothingGlyph.rain:
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.2, h * 0.5)
            ..cubicTo(w * 0.2, h * 0.3, w * 0.38, h * 0.2, w * 0.5, h * 0.31)
            ..cubicTo(w * 0.62, h * 0.16, w * 0.82, h * 0.27, w * 0.8, h * 0.5)
            ..lineTo(w * 0.2, h * 0.5)
            ..close(),
          stroke,
        );
        for (var i = 0; i < 3; i++) {
          final x = w * (0.32 + i * 0.18);
          canvas.drawLine(
              Offset(x, h * 0.63), Offset(x - w * 0.04, h * 0.82), stroke);
        }
        break;
      case SoothingGlyph.musicBox:
        canvas.drawCircle(Offset(w * 0.34, h * 0.72), w * 0.11, fill);
        canvas.drawLine(
            Offset(w * 0.45, h * 0.72), Offset(w * 0.45, h * 0.26), stroke);
        canvas.drawLine(
            Offset(w * 0.45, h * 0.26), Offset(w * 0.7, h * 0.2), stroke);
        canvas.drawCircle(Offset(w * 0.7, h * 0.22), w * 0.085, fill);
        break;
      case SoothingGlyph.heartbeat:
        final heart = Path()
          ..moveTo(w * 0.5, h * 0.8)
          ..cubicTo(w * 0.12, h * 0.56, w * 0.18, h * 0.18, w * 0.5, h * 0.34)
          ..cubicTo(w * 0.82, h * 0.18, w * 0.88, h * 0.56, w * 0.5, h * 0.8)
          ..close();
        canvas.drawPath(heart, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.24, h * 0.52)
            ..lineTo(w * 0.4, h * 0.52)
            ..lineTo(w * 0.5, h * 0.4)
            ..lineTo(w * 0.6, h * 0.62)
            ..lineTo(w * 0.68, h * 0.52)
            ..lineTo(w * 0.78, h * 0.52),
          stroke,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant SoothingGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
