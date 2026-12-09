import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcard_provider.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/peekaboo_art.dart';

/// ① 까꿍 놀이 (0~18개월)
/// 가림막을 톡 누르면 동물 친구가 튀어나오며 "까꿍!" 하고 말해 준다.
/// 대상 영속성(사라진 것이 다시 나타난다)을 놀이로 익히는 화면.
class PeekabooScreen extends ConsumerStatefulWidget {
  const PeekabooScreen({super.key});

  @override
  ConsumerState<PeekabooScreen> createState() => _PeekabooScreenState();
}

class _PeekabooScreenState extends ConsumerState<PeekabooScreen>
    with TickerProviderStateMixin {
  late final AnimationController _cover; // 0 닫힘 ~ 1 열림
  late final AnimationController _pop; // 친구가 튀어나오는 탄성
  late final AnimationController _idle; // 안내 문구 숨쉬기
  late final AnimationController _spark; // 반짝이
  Timer? _autoClose;

  int _index = 0;
  int _round = 0;
  bool _revealed = false;

  PeekabooFriend get _friend => PeekabooFriend.all[_index];
  PeekabooCoverKind get _coverKind =>
      PeekabooCoverKind.values[_round % PeekabooCoverKind.values.length];

  @override
  void initState() {
    super.initState();
    _cover = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _spark = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void dispose() {
    _autoClose?.cancel();
    _cover.dispose();
    _pop.dispose();
    _idle.dispose();
    _spark.dispose();
    super.dispose();
  }

  void _onTapStage() {
    if (_cover.isAnimating || _pop.isAnimating) return;
    if (_revealed) {
      _hide();
    } else {
      _reveal();
    }
  }

  void _reveal() {
    final isKor = ref.read(flashcardNotifierProvider).isKor;
    final friend = _friend;
    setState(() => _revealed = true);
    _cover.forward();
    _pop.forward(from: 0);
    _spark.forward(from: 0);
    HapticFeedback.selectionClick();
    ref.read(ttsServiceProvider).speak(
          isKor ? '까꿍! ${friend.korName}!' : 'Peekaboo! ${friend.engName}!',
          isKor ? 'kor' : 'eng',
        );
    _autoClose?.cancel();
    _autoClose = Timer(const Duration(milliseconds: 2500), _hide);
  }

  void _hide() {
    _autoClose?.cancel();
    if (!_revealed) return;
    setState(() => _revealed = false);
    _pop.animateTo(0, duration: const Duration(milliseconds: 220));
    _cover.reverse().then((_) {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % PeekabooFriend.all.length;
        _round++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isKor = ref.watch(flashcardNotifierProvider).isKor;
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final friend = _friend;

    return Scaffold(
      backgroundColor: BoardColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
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
                      Text(isKor ? '까꿍 놀이' : 'Peekaboo', style: BoardText.h2),
                      Text(
                        isKor ? '톡 누르면 짠!' : 'Tap and surprise!',
                        style: BoardText.caption,
                      ),
                    ],
                  ),
                  const Spacer(),
                  LangPill(isKor: isKor, onToggle: notifier.toggleLanguage),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 0.7,
                    child: GestureDetector(
                      key: const ValueKey('peekaboo-stage'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _onTapStage,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final side = math.min(
                            constraints.maxWidth * 0.95,
                            constraints.maxHeight * 0.6,
                          );
                          return Container(
                            decoration: BoardTheme.surface(
                              color: Color.alphaBlend(
                                friend.tint.withValues(alpha: 0.5),
                                Colors.white,
                              ),
                              radius: 32,
                              borderColor: friend.tint,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                const Positioned.fill(child: _StageBackdrop()),
                                // 친구 + 이름표
                                Positioned.fill(
                                  child: Align(
                                    alignment: const Alignment(0, 0.02),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Transform.translate(
                                          offset:
                                              Offset(0, (1 - _popCurve) * 46),
                                          child: Transform.scale(
                                            scale: 0.55 + 0.45 * _popCurve,
                                            child: Image.asset(
                                              friend.asset,
                                              width: side,
                                              height: side,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        AnimatedBuilder(
                                          animation: _pop,
                                          builder: (context, child) => Opacity(
                                            opacity: ((_pop.value - 0.25) / 0.4)
                                                .clamp(0.0, 1.0),
                                            child: child,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 22, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.95),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                  color: friend.tint, width: 2),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: BoardColors.ink
                                                      .withValues(alpha: 0.08),
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              friend.name(isKor),
                                              style: BoardText.h2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // 반짝이
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: AnimatedBuilder(
                                      animation: _spark,
                                      builder: (context, _) => CustomPaint(
                                        painter: PeekabooBurstPainter(
                                          progress: _spark.value,
                                          tint: friend.tint,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // 가림막
                                Positioned.fill(
                                  child: AnimatedBuilder(
                                    animation: _cover,
                                    builder: (context, child) => PeekabooCover(
                                      kind: _coverKind,
                                      open: Curves.easeInOutCubic
                                          .transform(_cover.value),
                                    ),
                                  ),
                                ),
                                // 닫혀 있을 때의 안내
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 14,
                                  child: IgnorePointer(
                                    child: Opacity(
                                      opacity: (1 - _cover.value * 3)
                                          .clamp(0.0, 1.0),
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.9),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            isKor
                                                ? '화면을 톡 눌러 보세요'
                                                : 'Tap anywhere!',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: BoardColors.inkSoft,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isKor
                          ? '다시 누르면 다음 친구가 기다려요'
                          : 'Tap again for the next friend',
                      style: BoardText.caption,
                    ),
                  ),
                  for (var i = 0; i < PeekabooFriend.all.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(left: 4),
                      width: i == _index ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color:
                            i == _index ? BoardColors.orange : BoardColors.line,
                        borderRadius: BorderRadius.circular(99),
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

  double get _popCurve =>
      Curves.elasticOut.transform(_pop.value.clamp(0.0, 1.0));
}

/// 놀이판 배경: 부드러운 빛무리와 점선 무늬.
class _StageBackdrop extends StatelessWidget {
  const _StageBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BackdropPainter());
  }
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.46);
    final glow = Rect.fromCircle(center: center, radius: size.width * 0.62);
    canvas.drawCircle(
      center,
      size.width * 0.62,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
        ).createShader(glow),
    );

    final dot = Paint()..color = Colors.white.withValues(alpha: 0.45);
    for (var row = 0; row < 7; row++) {
      for (var col = 0; col < 6; col++) {
        final x = size.width * (0.1 + col * 0.16) + (row.isOdd ? 12 : 0);
        final y = size.height * (0.08 + row * 0.14);
        canvas.drawCircle(Offset(x, y), 3, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}
