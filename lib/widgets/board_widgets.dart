import 'package:material_ui/material_ui.dart';

import '../theme/board_theme.dart';

/// 한글 / ENG 알약 토글.
class LangPill extends StatelessWidget {
  final bool isKor;
  final VoidCallback onToggle;

  const LangPill({super.key, required this.isKor, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isKor ? '언어: 한글' : 'Language: English',
      child: GestureDetector(
        onTap: onToggle,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoardTheme.surface(radius: 999, shadow: false),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _segment('한글', isKor),
              _segment('ENG', !isKor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(String label, bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? BoardColors.orange : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          color: active ? Colors.white : BoardColors.inkFaint,
        ),
      ),
    );
  }
}

/// 동그란 흰 버튼(뒤로가기, 부모 설정 등).
class CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? background;
  final Color? iconColor;
  final String? tooltip;

  const CircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.background,
    this.iconColor,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background ?? BoardColors.card,
          shape: BoxShape.circle,
          border: Border.all(color: BoardColors.line, width: 2),
        ),
        child: Icon(
          icon,
          size: size * 0.5,
          color: iconColor ?? BoardColors.ink,
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// 카테고리 바로가기 칩(동그란 실사 썸네일 + 이름).
class CategoryChip extends StatelessWidget {
  final String label;
  final Widget? thumbnail;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  const CategoryChip({
    super.key,
    required this.label,
    required this.tint,
    required this.selected,
    required this.onTap,
    this.thumbnail,
    this.size = 78,
  });

  @override
  Widget build(BuildContext context) {
    final circle = size - 12;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: circle,
              height: circle,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: selected ? BoardColors.orange : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? BoardColors.orange : BoardColors.line,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: ColoredBox(
                  color: tint,
                  child: thumbnail ??
                      const Icon(
                        Icons.photo_outlined,
                        size: 24,
                        color: BoardColors.inkFaint,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: selected ? BoardColors.orangeDeep : BoardColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 성장 단계 메뉴 카드(초점 카드 / 사물 카드 / 그림 찾기).
class StageCard extends StatelessWidget {
  final Color tint;
  final String badge;
  final String title;
  final String subtitle;
  final MiniGlyphKind glyph;
  final VoidCallback onTap;

  const StageCard({
    super.key,
    required this.tint,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
        decoration:
            BoardTheme.surface(color: tint, radius: 26, borderColor: tint),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(child: MiniGlyph(kind: glyph, size: 38)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: BoardColors.inkSoft,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(title, style: BoardText.h2),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: BoardText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chevron_right_rounded,
                  size: 20, color: BoardColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// 주황색 스피커(발음) 버튼.
class SpeakerButton extends StatelessWidget {
  final VoidCallback onTap;
  final double size;
  final String? label;
  final bool busy;

  const SpeakerButton({
    super.key,
    required this.onTap,
    this.size = 54,
    this.label,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final circle = GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: BoardColors.orange,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: BoardColors.orangeDeep, offset: Offset(0, 3)),
          ],
        ),
        child: Icon(
          busy ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );

    if (label == null) {
      return Tooltip(message: '발음 듣기', child: circle);
    }
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          circle,
          const SizedBox(width: 8),
          Text(label!, style: BoardText.title),
        ],
      ),
    );
  }
}

/// 곰돌이 + 말풍선.
class BearBubble extends StatelessWidget {
  final String message;
  final double bearSize;
  final bool large;

  const BearBubble({
    super.key,
    required this.message,
    this.bearSize = 56,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Image.asset(
          'assets/images/bear_character.png',
          width: bearSize,
          height: bearSize,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.pets, size: bearSize * 0.8, color: BoardColors.orange),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: large ? 18 : 14,
              vertical: large ? 14 : 10,
            ),
            decoration: BoardTheme.surface(radius: 20),
            child: Text(
              message,
              style: large
                  ? BoardText.h2
                  : const TextStyle(fontSize: 15, color: BoardColors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// 홈 배경의 옅은 파스텔 블롭.
class PaperBackdrop extends StatelessWidget {
  final Widget child;

  const PaperBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BoardColors.paper,
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -40,
            child: _blob(BoardColors.sky, 180),
          ),
          Positioned(
            top: 140,
            left: -70,
            child: _blob(BoardColors.apricot, 160),
          ),
          Positioned(
            bottom: -50,
            right: -30,
            child: _blob(BoardColors.mint, 170),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }

  Widget _blob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
    );
  }
}

enum MiniGlyphKind { focus, cards, quiz }

/// 단계 카드 아이콘(그림 대신 직접 그린 보드북 아이콘).
class MiniGlyph extends StatelessWidget {
  final MiniGlyphKind kind;
  final double size;

  const MiniGlyph({super.key, required this.kind, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MiniGlyphPainter(kind)),
    );
  }
}

class _MiniGlyphPainter extends CustomPainter {
  final MiniGlyphKind kind;

  _MiniGlyphPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final ink = Paint()
      ..color = BoardColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round;
    final fillInk = Paint()..color = BoardColors.ink;
    final orange = Paint()..color = BoardColors.orange;
    final orangeStroke = Paint()
      ..color = BoardColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;

    switch (kind) {
      case MiniGlyphKind.focus:
        canvas.drawCircle(Offset(s / 2, s / 2), s * 0.42, ink);
        canvas.drawCircle(Offset(s / 2, s / 2), s * 0.28, ink);
        canvas.drawCircle(Offset(s / 2, s / 2), s * 0.13, orange);
        break;
      case MiniGlyphKind.cards:
        final back = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.16, s * 0.10, s * 0.58, s * 0.72),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(back, ink);
        final front = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.30, s * 0.26, s * 0.58, s * 0.64),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(front, Paint()..color = Colors.white);
        canvas.drawRRect(front, ink);
        canvas.drawCircle(Offset(s * 0.46, s * 0.44), s * 0.07, orange);
        final hill = Path()
          ..moveTo(s * 0.36, s * 0.78)
          ..lineTo(s * 0.52, s * 0.56)
          ..lineTo(s * 0.66, s * 0.74)
          ..lineTo(s * 0.74, s * 0.66)
          ..lineTo(s * 0.82, s * 0.78)
          ..close();
        canvas.drawPath(hill, fillInk);
        break;
      case MiniGlyphKind.quiz:
        final left = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.06, s * 0.24, s * 0.44, s * 0.44),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(left, Paint()..color = Colors.white);
        canvas.drawRRect(left, ink);
        final right = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.50, s * 0.40, s * 0.44, s * 0.44),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(right, Paint()..color = Colors.white);
        canvas.drawRRect(right, ink);
        canvas.drawCircle(Offset(s * 0.28, s * 0.46), s * 0.075, orange);
        final check = Path()
          ..moveTo(s * 0.60, s * 0.63)
          ..lineTo(s * 0.66, s * 0.69)
          ..lineTo(s * 0.76, s * 0.56);
        canvas.drawPath(check, orangeStroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MiniGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
