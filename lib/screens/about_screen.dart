import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../providers/flashcard_provider.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';

/// 앱 소개: 부모님이 읽는 짧은 설명.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isKor = ref.watch(flashcardNotifierProvider).isKor;

    return Scaffold(
      backgroundColor: BoardColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Row(
              children: [
                CircleButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: isKor ? '뒤로' : 'Back',
                  onTap: () => context.pop(),
                ),
                const SizedBox(width: 12),
                Text(isKor ? '앱 소개' : 'About', style: BoardText.h2),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration:
                  BoardTheme.surface(color: BoardColors.sky, radius: 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Image.asset(
                          'assets/images/bear_character.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(Icons.pets,
                              color: BoardColors.orange, size: 32),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('FlashKids',
                                style: TextStyle(
                                    fontSize: 24, color: BoardColors.ink)),
                            Text(
                              isKor
                                  ? '0~2세를 위한 첫 번째 그림 카드'
                                  : 'First picture cards for ages 0-2',
                              style: BoardText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isKor
                        ? '두꺼운 보드북처럼 단순하고 선명하게 만들었어요. 아이가 손으로 넘기고, 소리를 듣고, 그림을 고르는 것만으로도 충분한 놀이가 됩니다.'
                        : 'Simple and clear, like a thick board book. Swiping, listening and choosing a picture is play enough.',
                    style: const TextStyle(
                        fontSize: 14, height: 1.6, color: BoardColors.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _AboutCard(
              title: isKor ? '이렇게 놀아요' : 'How to play',
              rows: isKor
                  ? const [
                      '초점 카드 · 0~6개월 흑백 고대비 패턴',
                      '사물 카드 · 8가지 핵심 실사 사진',
                      '그림 찾기 · 소리를 듣고 그림 고르기',
                    ]
                  : const [
                      'Focus cards · high-contrast patterns, 0-6 months',
                      'Picture cards · 8 core photo sets',
                      'Find the picture · listen and pick',
                    ],
            ),
            const SizedBox(height: 12),
            _AboutCard(
              title: isKor ? '부모님을 위한 안내' : 'For parents',
              rows: isKor
                  ? const [
                      '카드 화면 오른쪽 위 자물쇠에서 자동 넘김·글자 숨기기 설정',
                      '그림 찾기는 2장·3장 보기를 고를 수 있어요',
                      '설정은 앱을 다시 열어도 그대로 유지돼요',
                    ]
                  : const [
                      'Auto play and hide-word live behind the lock icon',
                      'Quiz can show 2 or 3 pictures',
                      'Settings are remembered after restart',
                    ],
            ),
            const SizedBox(height: 12),
            _AboutCard(
              title: isKor ? '사진 자료' : 'Photo credits',
              rows: isKor
                  ? const [
                      '몬테소리 사물 인지 카드 자료(baby-flashcard, GitHub)의 실사 이미지를 사용합니다.',
                      '앱 버전 ${AppConstants.appVersion}',
                    ]
                  : const [
                      'Real photos from the baby-flashcard Montessori picture set (GitHub).',
                      'App version ${AppConstants.appVersion}',
                    ],
            ),
            const SizedBox(height: 18),
            Text(
              isKor ? '문의: sb2chun@gmail.com' : 'Contact: sb2chun@gmail.com',
              style: const TextStyle(fontSize: 12, color: BoardColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final String title;
  final List<String> rows;

  const _AboutCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoardTheme.surface(color: Colors.white, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: BoardText.title),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 8),
                    child: SizedBox(
                      width: 6,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: BoardColors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: Text(row, style: BoardText.caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
