import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 톡톡 놀이에 쓰는 모양.
enum PopShape { bubble, star, petal, heart, note, gem }

/// 톡톡 놀이 테마 칩.
enum PopTheme { random, bubbles, stars, flowers }

extension PopShapeText on PopShape {
  String kor() => switch (this) {
        PopShape.bubble => '비눗방울',
        PopShape.star => '반짝별',
        PopShape.petal => '꽃',
        PopShape.heart => '하트',
        PopShape.note => '음표',
        PopShape.gem => '보석',
      };

  String eng() => switch (this) {
        PopShape.bubble => 'bubble',
        PopShape.star => 'star',
        PopShape.petal => 'flower',
        PopShape.heart => 'heart',
        PopShape.note => 'music note',
        PopShape.gem => 'gem',
      };
}

extension PopThemeText on PopTheme {
  String label(bool isKor) => switch (this) {
        PopTheme.random => isKor ? '랜덤 믹스' : 'Mix',
        PopTheme.bubbles => isKor ? '비눗방울' : 'Bubbles',
        PopTheme.stars => isKor ? '반짝별' : 'Stars',
        PopTheme.flowers => isKor ? '꽃·하트' : 'Flowers',
      };

  IconData icon() => switch (this) {
        PopTheme.random => Icons.shuffle_rounded,
        PopTheme.bubbles => Icons.bubble_chart_rounded,
        PopTheme.stars => Icons.star_rounded,
        PopTheme.flowers => Icons.local_florist_rounded,
      };
}

/// 파티클 색과 이름.
class PopColor {
  final Color color;
  final String kor;
  final String eng;

  const PopColor(this.color, this.kor, this.eng);

  static const List<PopColor> all = [
    PopColor(Color(0xFFFF7FA8), '분홍', 'pink'),
    PopColor(Color(0xFFFFA45C), '살구', 'peach'),
    PopColor(Color(0xFF64C3F2), '하늘', 'blue'),
    PopColor(Color(0xFF63CE8C), '민트', 'mint'),
    PopColor(Color(0xFFFFC93C), '노랑', 'yellow'),
    PopColor(Color(0xFFA98CF0), '보라', 'purple'),
  ];
}

class PopParticle {
  PopParticle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.shape,
    required this.color,
    required this.ttl,
    required this.gravity,
    required this.spin,
    required this.rotation,
    required this.wobble,
  }) : life = ttl;

  Offset position;
  Offset velocity;
  double size;
  PopShape shape;
  Color color;
  double ttl;
  double life;
  double gravity;
  double spin;
  double rotation;
  double wobble;

  /// 남은 수명 비율(1 → 0).
  double get progress => (life / ttl).clamp(0.0, 1.0);

  /// 사라질 때 부드럽게 흐려진다.
  double get opacity {
    final p = progress;
    if (p > 0.9) return (1 - p) / 0.1; // 태어날 때만 아주 짧게 나타난다
    return p < 0.3 ? p / 0.3 : 1.0;
  }
}

class PopRing {
  PopRing({required this.position, required this.color, required this.radius});

  final Offset position;
  final Color color;
  final double radius;
  double life = 0.55;
  final double ttl = 0.55;

  double get progress => (1 - life / ttl).clamp(0.0, 1.0);
}

/// 톡톡 놀이 파티클 시스템. 60fps로 돌며 스스로 중력·부력·흔들림을 계산한다.
class PopParticleSystem {
  static const int maxParticles = 320;

  final List<PopParticle> particles = [];
  final List<PopRing> rings = [];
  /// 매번 다른 모양이 나오도록 실행 시각으로 시드를 준다.
  final math.Random _rng = math.Random(
    DateTime.now().microsecondsSinceEpoch ^ 0x5DEECE66D,
  );

  double glow = 0;
  Color glowColor = PopColor.all.first.color;

  /// 마지막으로 터뜨린 모양·색(간헐적 TTS 안내에 쓴다).
  PopShape lastShape = PopShape.bubble;
  PopColor lastColor = PopColor.all.first;

  void burst(Offset at, PopTheme theme, {int count = 16}) {
    final shape = _pickShape(theme);
    final color = _pickColor(theme, shape);
    lastShape = shape;
    lastColor = color;
    glow = 1;
    glowColor = color.color;

    for (var i = 0; i < count; i++) {
      final pieceShape =
          theme == PopTheme.random ? _pickShape(PopTheme.random) : shape;
      final pieceColor = theme == PopTheme.random
          ? _pickColor(PopTheme.random, pieceShape)
          : color;
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 80 + _rng.nextDouble() * 240;
      particles.add(
        PopParticle(
          position: at +
              Offset(_rng.nextDouble() * 12 - 6, _rng.nextDouble() * 12 - 6),
          velocity: Offset(
              math.cos(angle) * speed, math.sin(angle) * speed * 0.9 - 40),
          size: 12 + _rng.nextDouble() * 28,
          shape: pieceShape,
          color: pieceColor.color,
          ttl: 1.1 + _rng.nextDouble() * 1.2,
          gravity: _gravityFor(pieceShape),
          spin: (_rng.nextDouble() - 0.5) * 6,
          rotation: _rng.nextDouble() * math.pi * 2,
          wobble: 10 + _rng.nextDouble() * 30,
        ),
      );
    }

    rings.add(
      PopRing(
          position: at,
          color: color.color,
          radius: 36 + _rng.nextDouble() * 16),
    );

    if (particles.length > maxParticles) {
      particles.removeRange(0, particles.length - maxParticles);
    }
  }

  PopShape _pickShape(PopTheme theme) {
    switch (theme) {
      case PopTheme.bubbles:
        return PopShape.bubble;
      case PopTheme.stars:
        return _rng.nextBool() ? PopShape.star : PopShape.gem;
      case PopTheme.flowers:
        return _rng.nextBool() ? PopShape.petal : PopShape.heart;
      case PopTheme.random:
        return PopShape.values[_rng.nextInt(PopShape.values.length)];
    }
  }

  PopColor _pickColor(PopTheme theme, PopShape shape) {
    if (theme == PopTheme.bubbles) {
      return PopColor.all[2 + _rng.nextInt(2)]; // 하늘·민트
    }
    if (theme == PopTheme.stars) {
      return PopColor.all[_rng.nextBool() ? 4 : 5]; // 노랑·보라
    }
    if (theme == PopTheme.flowers) {
      return PopColor.all[_rng.nextBool() ? 0 : 1]; // 분홍·살구
    }
    return PopColor.all[_rng.nextInt(PopColor.all.length)];
  }

  double _gravityFor(PopShape shape) => switch (shape) {
        PopShape.bubble => -120,
        PopShape.star => -40,
        PopShape.petal => 55,
        PopShape.heart => -70,
        PopShape.note => -95,
        PopShape.gem => 220,
      };

  void update(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.velocity = Offset(
        p.velocity.dx * (1 - 1.4 * dt),
        p.velocity.dy * (1 - 1.4 * dt) + p.gravity * dt,
      );
      final sway = math.sin(p.life * 5 + p.rotation) * p.wobble * dt;
      p.position = p.position + p.velocity * dt + Offset(sway, 0);
      p.rotation += p.spin * dt;
    }
    particles.removeWhere((p) => p.life <= 0);

    for (final ring in rings) {
      ring.life -= dt;
    }
    rings.removeWhere((r) => r.life <= 0);

    glow = math.max(0, glow - dt * 1.6);
  }

  void clear() {
    particles.clear();
    rings.clear();
    glow = 0;
  }

  bool get isIdle => particles.isEmpty && rings.isEmpty && glow <= 0.01;
}

/// 놀이판 배경 + 파티클을 한 번에 그리는 페인터.
class PopStagePainter extends CustomPainter {
  final PopParticleSystem system;

  PopStagePainter({required this.system, required Listenable repaint})
      : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    // 배경: 은은한 파스텔 + 터질 때 번지는 빛
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFDF7), Color(0xFFEFF7FF)],
        ).createShader(rect),
    );

    if (system.glow > 0.02) {
      final center = Offset(size.width / 2, size.height * 0.45);
      final radius = size.width * (0.45 + 0.3 * system.glow);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              system.glowColor.withValues(alpha: 0.30 * system.glow),
              system.glowColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    for (final ring in system.rings) {
      final p = ring.progress;
      canvas.drawCircle(
        ring.position,
        ring.radius * (0.5 + p * 1.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - p) + 1
          ..color = ring.color.withValues(alpha: 0.55 * (1 - p)),
      );
    }

    for (final p in system.particles) {
      canvas.save();
      canvas.translate(p.position.dx, p.position.dy);
      canvas.rotate(p.rotation);
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity.clamp(0, 1));
      _drawShape(canvas, p.shape, p.size, paint, p.color);
      canvas.restore();
    }
  }

  void _drawShape(
      Canvas canvas, PopShape shape, double s, Paint paint, Color color) {
    switch (shape) {
      case PopShape.bubble:
        canvas.drawCircle(Offset.zero, s * 0.5, paint);
        canvas.drawCircle(
          Offset.zero,
          s * 0.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.1
            ..color = Colors.white.withValues(alpha: paint.color.a * 0.8),
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(-s * 0.16, -s * 0.18),
              width: s * 0.28,
              height: s * 0.2),
          Paint()..color = Colors.white.withValues(alpha: paint.color.a * 0.85),
        );
        break;
      case PopShape.star:
        canvas.drawPath(_starPath(s * 0.62, 5), paint);
        break;
      case PopShape.petal:
        for (var i = 0; i < 5; i++) {
          canvas.save();
          canvas.rotate(i * math.pi * 2 / 5);
          canvas.drawOval(
            Rect.fromCenter(
                center: Offset(0, -s * 0.3), width: s * 0.42, height: s * 0.52),
            paint,
          );
          canvas.restore();
        }
        canvas.drawCircle(
          Offset.zero,
          s * 0.16,
          Paint()..color = Colors.white.withValues(alpha: paint.color.a * 0.9),
        );
        break;
      case PopShape.heart:
        canvas.drawPath(_heartPath(s * 0.5), paint);
        break;
      case PopShape.note:
        canvas.drawCircle(Offset(-s * 0.16, s * 0.3), s * 0.2, paint);
        canvas.drawLine(
          Offset(-s * 0.02, s * 0.3),
          Offset(-s * 0.02, -s * 0.4),
          Paint()
            ..color = paint.color
            ..strokeWidth = s * 0.11
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(
          Path()
            ..moveTo(-s * 0.02, -s * 0.42)
            ..quadraticBezierTo(s * 0.34, -s * 0.36, s * 0.28, -s * 0.1)
            ..lineTo(s * 0.2, -s * 0.14)
            ..quadraticBezierTo(s * 0.22, -s * 0.3, -s * 0.02, -s * 0.26)
            ..close(),
          paint,
        );
        break;
      case PopShape.gem:
        final path = Path()
          ..moveTo(0, -s * 0.55)
          ..lineTo(s * 0.45, -s * 0.1)
          ..lineTo(0, s * 0.55)
          ..lineTo(-s * 0.45, -s * 0.1)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawLine(
          Offset(-s * 0.45, -s * 0.1),
          Offset(s * 0.45, -s * 0.1),
          Paint()
            ..color = Colors.white.withValues(alpha: paint.color.a * 0.7)
            ..strokeWidth = s * 0.06,
        );
        break;
    }
  }

  Path _starPath(double radius, int points) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = i * math.pi / points - math.pi / 2;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  Path _heartPath(double radius) {
    return Path()
      ..moveTo(0, radius * 0.9)
      ..cubicTo(-radius * 1.5, -radius * 0.2, -radius * 0.7, -radius * 1.2, 0,
          -radius * 0.45)
      ..cubicTo(radius * 0.7, -radius * 1.2, radius * 1.5, -radius * 0.2, 0,
          radius * 0.9)
      ..close();
  }

  @override
  bool shouldRepaint(covariant PopStagePainter oldDelegate) => true;
}
