import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcard_provider.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/focus_patterns.dart';

/// 0~6개월 시각 자극용 초점 카드.
/// 0~3개월은 흑백, 3~6개월은 흑백 + 빨강·노랑 포인트.
class FocusCardScreen extends ConsumerStatefulWidget {
  const FocusCardScreen({super.key});

  @override
  ConsumerState<FocusCardScreen> createState() => _FocusCardScreenState();
}

class _FocusCardScreenState extends ConsumerState<FocusCardScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _breathe;
  Timer? _autoTimer;
  int _index = 0;
  bool _accent = false;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _startAutoPlay();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _breathe.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoTimer?.cancel();
    if (!_playing) return;
    _autoTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      final next = (_index + 1) % FocusPattern.all.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _togglePlaying() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _startAutoPlay();
    } else {
      _autoTimer?.cancel();
    }
  }

  void _setAccent(bool accent) {
    if (_accent == accent) return;
    setState(() => _accent = accent);
  }

  @override
  Widget build(BuildContext context) {
    final isKor = ref.watch(flashcardNotifierProvider).isKor;
    return Scaffold(
      backgroundColor: BoardColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Row(
                children: [
                  CircleButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: isKor ? '뒤로' : 'Back',
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isKor ? '초점 카드' : 'Focus Cards',
                          style: BoardText.h2),
                      Text(
                        isKor ? '눈으로 따라가며 봐요' : 'Follow with the eyes',
                        style: BoardText.caption,
                      ),
                    ],
                  ),
                  const Spacer(),
                  _StageToggle(
                    accent: _accent,
                    isKor: isKor,
                    onChange: _setAccent,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AnimatedBuilder(
                  animation: _breathe,
                  builder: (_, child) {
                    final t = Curves.easeInOut.transform(_breathe.value);
                    return Transform.scale(
                      scale: 0.995 + t * 0.012,
                      child: child,
                    );
                  },
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemCount: FocusPattern.all.length,
                    itemBuilder: (context, index) {
                      final pattern = FocusPattern.all[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 2, vertical: 4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: CustomPaint(
                            painter: FocusPatternPainter(
                              pattern: pattern,
                              accent: _accent,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              child: Row(
                children: [
                  Text(
                    FocusPattern.all[_index].label,
                    style: const TextStyle(
                        fontSize: 13, color: BoardColors.inkFaint),
                  ),
                  const Spacer(),
                  Text(
                    '${_index + 1} / ${FocusPattern.all.length}',
                    style: const TextStyle(
                        fontSize: 13, color: BoardColors.inkFaint),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  FocusPattern.all.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color:
                          i == _index ? BoardColors.orange : BoardColors.line,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isKor ? '좌우로 넘겨 보세요' : 'Swipe left or right',
                      style: BoardText.caption,
                    ),
                  ),
                  GestureDetector(
                    onTap: _togglePlaying,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        color: _playing ? BoardColors.orange : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              _playing ? BoardColors.orange : BoardColors.line,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 18,
                            color: _playing ? Colors.white : BoardColors.ink,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _playing
                                ? (isKor ? '자동 넘김' : 'Auto')
                                : (isKor ? '멈춤' : 'Paused'),
                            style: TextStyle(
                              fontSize: 13,
                              color: _playing ? Colors.white : BoardColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageToggle extends StatelessWidget {
  final bool accent;
  final bool isKor;
  final ValueChanged<bool> onChange;

  const _StageToggle({
    required this.accent,
    required this.isKor,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoardTheme.surface(radius: 999, shadow: false),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment(
            isKor ? '0~3개월' : '0-3m',
            !accent,
            () => onChange(false),
          ),
          _segment(
            isKor ? '3~6개월' : '3-6m',
            accent,
            () => onChange(true),
          ),
        ],
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? BoardColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: active ? Colors.white : BoardColors.inkFaint,
          ),
        ),
      ),
    );
  }
}
