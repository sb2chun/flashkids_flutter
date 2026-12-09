import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcard_provider.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/play_hub_section.dart';

/// 홈: 곰돌이 인사 + 한글/ENG 토글 + 부모 메뉴, 성장 단계 3대 메뉴.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(flashcardNotifierProvider.notifier).loadSettings();
    });
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(flashcardNotifierProvider);
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final isKor = state.isKor;

    return Scaffold(
      body: PaperBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              _Header(
                isKor: isKor,
                float: _float,
                onLangToggle: notifier.toggleLanguage,
                onParentMenu: () => context.push('/parent'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    isKor ? '성장 단계' : 'GROWTH STAGE',
                    style: const TextStyle(
                      fontSize: 13,
                      letterSpacing: 1.2,
                      color: BoardColors.inkFaint,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    isKor ? '고르면 바로 시작해요' : 'Pick one to start',
                    style: BoardText.caption,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _FadeUp(
                delayMs: 0,
                child: StageCard(
                  tint: BoardColors.sky,
                  badge: isKor ? '0~6개월' : '0-6 months',
                  title: isKor ? '초점 카드' : 'Focus Cards',
                  subtitle: isKor
                      ? '흑백 · 원색 시각 자극 패턴'
                      : 'High-contrast black & white patterns',
                  glyph: MiniGlyphKind.focus,
                  onTap: () => context.push('/focus'),
                ),
              ),
              const SizedBox(height: 10),
              _FadeUp(
                delayMs: 80,
                child: StageCard(
                  tint: BoardColors.apricot,
                  badge: isKor ? '6~24개월' : '6-24 months',
                  title: isKor ? '사물 카드' : 'Picture Cards',
                  subtitle:
                      isKor ? '핵심 8종 실사 플래시카드' : '8 core photo flashcard sets',
                  glyph: MiniGlyphKind.cards,
                  onTap: () => context.push('/flashcards'),
                ),
              ),
              const SizedBox(height: 10),
              _FadeUp(
                delayMs: 160,
                child: StageCard(
                  tint: BoardColors.mint,
                  badge: isKor ? '2세+' : '24 months+',
                  title: isKor ? '그림 찾기' : 'Find the Picture',
                  subtitle: isKor
                      ? '소리를 듣고 그림을 골라요'
                      : 'Listen and pick the right picture',
                  glyph: MiniGlyphKind.quiz,
                  onTap: () => context.push('/quiz'),
                ),
              ),
              const SizedBox(height: 18),
              _FadeUp(
                delayMs: 220,
                child: PlayHubSection(isKor: isKor),
              ),
              const SizedBox(height: 16),
              _TipCard(isKor: isKor),
              const SizedBox(height: 10),
              _ParentHint(isKor: isKor),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool isKor;
  final Animation<double> float;
  final VoidCallback onLangToggle;
  final VoidCallback onParentMenu;

  const _Header({
    required this.isKor,
    required this.float,
    required this.onLangToggle,
    required this.onParentMenu,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AnimatedBuilder(
              animation: float,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, -3 + float.value * 6),
                child: child,
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: BoardColors.apricot,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(2),
                child: Image.asset(
                  'assets/images/bear_character.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(Icons.pets,
                      color: BoardColors.orange, size: 28),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isKor ? '안녕, 우리 아기!' : 'Hi, little one!',
                    style: BoardText.h2,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isKor ? '오늘은 어떤 그림 볼까?' : 'What shall we look at today?',
                    style: BoardText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            CircleButton(
              icon: Icons.settings_outlined,
              tooltip: isKor ? '부모님 메뉴' : 'Parent menu',
              onTap: onParentMenu,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const _MiniBearTitle(),
            const Spacer(),
            LangPill(isKor: isKor, onToggle: onLangToggle),
          ],
        ),
      ],
    );
  }
}

class _MiniBearTitle extends StatelessWidget {
  const _MiniBearTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: BoardColors.orange,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(color: BoardColors.orangeDeep, offset: Offset(0, 2)),
            ],
          ),
          child: const Text(
            'FlashKids',
            style: TextStyle(fontSize: 13, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// 찬찬히 읽어 주는 팁 한 줄.
class _TipCard extends StatelessWidget {
  final bool isKor;

  const _TipCard({required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoardTheme.surface(
        color: BoardColors.mint.withValues(alpha: 0.55),
        radius: 20,
        borderColor: BoardColors.mintDeep.withValues(alpha: 0.4),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.record_voice_over_rounded,
                size: 18, color: BoardColors.orange),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isKor ? '카드를 눌러 소리를 들려주세요' : 'Tap a card to hear the word',
                  style: const TextStyle(fontSize: 14, color: BoardColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  isKor
                      ? '아이 눈을 보며 천천히 한 번 더 읽어 주면 좋아요'
                      : 'Say it once more, slowly, looking at your child',
                  style: BoardText.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentHint extends StatelessWidget {
  final bool isKor;

  const _ParentHint({required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.info_outline, size: 15, color: BoardColors.inkFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            isKor
                ? '전체 카테고리와 앱 소개는 오른쪽 위 부모님 메뉴에 있어요'
                : 'All categories and app info are in the parent menu (top right)',
            style: const TextStyle(fontSize: 11.5, color: BoardColors.inkFaint),
          ),
        ),
      ],
    );
  }
}

/// 카드가 살짝 떠오르며 나타나는 입장 애니메이션.
class _FadeUp extends StatefulWidget {
  final Widget child;
  final int delayMs;

  const _FadeUp({required this.child, required this.delayMs});

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (_, child) => Opacity(
        opacity: _curved.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - _curved.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
