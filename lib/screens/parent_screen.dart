import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../providers/flashcard_provider.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';

/// 부모님 메뉴: 아이 단계 안내, 설정, 전체 카테고리·앱 소개로 가는 길.
class ParentScreen extends ConsumerWidget {
  const ParentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(flashcardNotifierProvider);
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final isKor = state.isKor;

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isKor ? '부모님 메뉴' : 'Parent Menu',
                          style: BoardText.h2),
                      const Text('FlashKids · v${AppConstants.appVersion}',
                          style: BoardText.caption),
                    ],
                  ),
                ),
                LangPill(isKor: isKor, onToggle: notifier.toggleLanguage),
              ],
            ),
            const SizedBox(height: 22),
            _SectionTitle(
              title: isKor ? '아이 성장 단계' : 'Growth stages',
              isKor: isKor,
            ),
            const SizedBox(height: 8),
            _InfoTile(
              tint: BoardColors.sky,
              glyph: MiniGlyphKind.focus,
              title: isKor ? '초점 카드 · 0~6개월' : 'Focus cards · 0-6 months',
              body: isKor
                  ? '흑백 고대비 패턴으로 시각을 자극해요. 3~6개월에는 빨강·노랑 포인트를 켜 주세요.'
                  : 'High-contrast black & white patterns. Turn on red/yellow accents from 3 months.',
              onTap: () => context.push('/focus'),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              tint: BoardColors.apricot,
              glyph: MiniGlyphKind.cards,
              title: isKor ? '사물 카드 · 6~24개월' : 'Picture cards · 6-24 months',
              body: isKor
                  ? '실사 사진 8종 세트. 자동 넘김 간격·섞기·글자 숨기기는 카드 화면 오른쪽 위 자물쇠에서 바꿔요.'
                  : '8 photo sets. Adjust auto play, shuffle and hide-word from the lock icon on the card screen.',
              onTap: () => context.push('/flashcards'),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              tint: BoardColors.mint,
              glyph: MiniGlyphKind.quiz,
              title: isKor ? '그림 찾기 · 2세+' : 'Find the picture · 24 months+',
              body: isKor
                  ? '소리를 듣고 그림을 고르는 놀이예요. 한 번에 보여 줄 그림 수를 2장·3장에서 고를 수 있어요.'
                  : 'Listen and pick. Choose 2 or 3 pictures per question.',
              onTap: () => context.push('/quiz'),
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: isKor ? '설정' : 'Settings', isKor: isKor),
            const SizedBox(height: 8),
            _SettingRow(
              label: isKor ? '언어' : 'Language',
              trailing:
                  LangPill(isKor: isKor, onToggle: notifier.toggleLanguage),
            ),
            _SettingRow(
              label: isKor ? '카드 자동 넘김' : 'Card auto play',
              trailing: Switch(
                value: state.isAutoPlay,
                onChanged: (_) => notifier.toggleAutoPlay(),
                activeThumbColor: Colors.white,
                activeTrackColor: BoardColors.orange,
                inactiveTrackColor: BoardColors.line,
                inactiveThumbColor: Colors.white,
              ),
            ),
            _SettingRow(
              label: isKor ? '넘김 간격' : 'Interval',
              onTap: () {
                final next = switch (state.intervalSeconds) {
                  3 => 5,
                  5 => 8,
                  _ => 3,
                };
                notifier.setInterval(next);
              },
              trailing: Text(
                '${state.intervalSeconds}${isKor ? '초' : 's'}',
                style: BoardText.title,
              ),
            ),
            _SettingRow(
              label: isKor ? '카드 섞기' : 'Shuffle',
              trailing: Switch(
                value: state.isRandom,
                onChanged: (_) {
                  final categories =
                      ref.read(categoriesProvider).valueOrNull ?? const [];
                  notifier.toggleRandom(categories);
                },
                activeThumbColor: Colors.white,
                activeTrackColor: BoardColors.orange,
                inactiveTrackColor: BoardColors.line,
                inactiveThumbColor: Colors.white,
              ),
            ),
            _SettingRow(
              label: isKor ? '글자 숨기기' : 'Hide the word',
              trailing: Switch(
                value: state.hideWord,
                onChanged: (_) => notifier.toggleHideWord(),
                activeThumbColor: Colors.white,
                activeTrackColor: BoardColors.orange,
                inactiveTrackColor: BoardColors.line,
                inactiveThumbColor: Colors.white,
              ),
            ),
            _SettingRow(
              label: isKor ? '그림 찾기 보기 수' : 'Quiz options',
              onTap: () => notifier
                  .setQuizOptionCount(state.quizOptionCount == 2 ? 3 : 2),
              trailing: Text(
                '${state.quizOptionCount}${isKor ? '장' : ''}',
                style: BoardText.title,
              ),
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: isKor ? '더 보기' : 'More', isKor: isKor),
            const SizedBox(height: 8),
            _LinkRow(
              icon: Icons.grid_view_rounded,
              label: isKor ? '전체 카테고리 보기 (15개)' : 'All categories (15)',
              onTap: () => context.push('/detail'),
            ),
            _LinkRow(
              icon: Icons.info_outline_rounded,
              label: isKor ? '앱 소개와 도움말' : 'About & help',
              onTap: () => context.push('/about'),
            ),
            const SizedBox(height: 22),
            Text(
              isKor
                  ? '사진은 몬테소리식 사물 인지 카드 자료(baby-flashcard)를 그대로 사용합니다.'
                  : 'Photos come from the baby-flashcard Montessori picture set.',
              style: const TextStyle(
                  fontSize: 11.5, height: 1.5, color: BoardColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isKor;

  const _SectionTitle({required this.title, required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: BoardText.title),
        const SizedBox(width: 8),
        Expanded(
          child: Container(height: 2, color: BoardColors.line),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final Color tint;
  final MiniGlyphKind glyph;
  final String title;
  final String body;
  final VoidCallback onTap;

  const _InfoTile({
    required this.tint,
    required this.glyph,
    required this.title,
    required this.body,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoardTheme.surface(color: Colors.white, radius: 22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: MiniGlyph(kind: glyph, size: 28)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: BoardText.title),
                  const SizedBox(height: 4),
                  Text(body, style: BoardText.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: BoardColors.inkFaint),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;

  const _SettingRow({
    required this.label,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: BoardText.body.copyWith(color: BoardColors.ink))),
          trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: row,
    );
  }
}

class _LinkRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _LinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoardTheme.surface(color: Colors.white, radius: 18),
        child: Row(
          children: [
            Icon(icon, size: 20, color: BoardColors.orange),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: BoardText.title)),
            const Icon(Icons.chevron_right_rounded,
                color: BoardColors.inkFaint),
          ],
        ),
      ),
    );
  }
}
