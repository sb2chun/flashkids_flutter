import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/board_theme.dart';

/// 홈 하단 '아기 놀이 & 달래기' 3분할 카드.
/// 0~2세 보드북 팔레트의 컴팩트 카드 세 장을 한 줄에 놓는다.
const Color _purple = Color(0xFF8E7AD1);

class PlayHubSection extends StatelessWidget {
  final bool isKor;

  const PlayHubSection({super.key, required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isKor ? '아기 놀이 & 달래기' : 'PLAY & SOOTHE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BoardText.h2.copyWith(fontSize: 18),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isKor ? '눌러서 바로 시작' : 'Tap to start',
              style: BoardText.caption,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: PlayHubCard(
                icon: Icons.visibility_rounded,
                iconColor: BoardColors.orange,
                tint: BoardColors.apricot,
                borderColor: BoardColors.apricotDeep,
                age: isKor ? '0~18개월' : '0-18m',
                title: isKor ? '까꿍 놀이' : 'Peekaboo',
                subtitle: isKor ? '톡 누르면 까꿍!' : 'Tap for peekaboo',
                onTap: () => context.push('/peekaboo'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PlayHubCard(
                icon: Icons.bubble_chart_rounded,
                iconColor: BoardColors.skyDeep,
                tint: BoardColors.sky,
                borderColor: BoardColors.skyDeep,
                age: isKor ? '6~24개월' : '6-24m',
                title: isKor ? '톡톡 놀이' : 'Pop Play',
                subtitle: isKor ? '방울·별·꽃 팡팡!' : 'Bubbles & stars',
                onTap: () => context.push('/pop'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PlayHubCard(
                icon: Icons.nightlight_round,
                iconColor: _purple,
                tint: BoardColors.lilac,
                borderColor: const Color(0xFFB9A9EF),
                age: isKor ? '0~24개월' : '0-24m',
                title: isKor ? '달래기 소리' : 'Soothing',
                subtitle: isKor ? '쉬~·빗소리·오르골' : 'Hush & lullaby',
                onTap: () => context.push('/soothing'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 3분할 카드 한 장(이모지 + 월령 + 이름 + 한 줄 설명).
class PlayHubCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color tint;
  final Color borderColor;
  final String age;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const PlayHubCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.tint,
    required this.borderColor,
    required this.age,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(tint.withValues(alpha: 0.85), Colors.white),
          borderRadius: BorderRadius.circular(22),
          border:
              Border.all(color: borderColor.withValues(alpha: 0.55), width: 2),
          boxShadow: const [
            BoxShadow(color: BoardColors.line, offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                age,
                maxLines: 1,
                style:
                    const TextStyle(fontSize: 10.5, color: BoardColors.inkSoft),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: BoardColors.ink),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.25,
                color: BoardColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
