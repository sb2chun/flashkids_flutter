import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcard_provider.dart';
import '../services/sound_service.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/pop_particles.dart';

/// ② 다이나믹 톡톡 놀이 (6~24개월)
/// 화면을 톡톡 누르거나 쓰다듬으면 비눗방울·별·꽃·하트가 터져 나온다.
class PopPlayScreen extends ConsumerStatefulWidget {
  const PopPlayScreen({super.key});

  @override
  ConsumerState<PopPlayScreen> createState() => _PopPlayScreenState();
}

class _PopPlayScreenState extends ConsumerState<PopPlayScreen>
    with SingleTickerProviderStateMixin {
  final PopParticleSystem _system = PopParticleSystem();
  final ValueNotifier<int> _repaint = ValueNotifier(0);
  late final Ticker _ticker;

  PopTheme _theme = PopTheme.random;
  Duration _lastTick = Duration.zero;
  Offset? _lastEmit;
  DateTime _lastSoundAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _taps = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _startTicker() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final raw = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000;
    _lastTick = elapsed;
    // 프레임이 밀렸을 때도 파티클이 순간이동하지 않도록 잘게 나눠 계산한다.
    var remaining = raw.clamp(0.0, 2.0);
    var steps = 0;
    while (remaining > 0 && steps < 60) {
      final step = remaining > 0.033 ? 0.033 : remaining;
      _system.update(step);
      remaining -= step;
      steps++;
    }
    _repaint.value++;
    if (_system.isIdle) {
      // 할 일이 없으면 프레임을 쉬게 한다(배터리·발열).
      _ticker.stop();
      _lastTick = Duration.zero;
    }
  }

  void _emit(Offset position, {bool fromMove = false}) {
    final now = DateTime.now();
    if (fromMove && _lastEmit != null) {
      // 쓰다듬는 동안 방울이 줄줄 따라오도록 촘촘히 터뜨린다.
      final distance = (position - _lastEmit!).distance;
      if (distance < 14) return;
    }
    _lastEmit = position;
    _system.burst(position, _theme);
    _startTicker();

    if (now.difference(_lastSoundAt).inMilliseconds >= 70) {
      _lastSoundAt = now;
      ref.read(tapSoundPlayerProvider).tap();
    }

    _taps++;
    if (_taps % 6 == 0) {
      final isKor = ref.read(flashcardNotifierProvider).isKor;
      final shape = _system.lastShape;
      final color = _system.lastColor;
      ref.read(ttsServiceProvider).speak(
            isKor
                ? '${color.kor} ${shape.kor()}!'
                : '${color.eng} ${shape.eng()}!',
            isKor ? 'kor' : 'eng',
          );
    }
    HapticFeedback.selectionClick();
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                      Text(isKor ? '톡톡 놀이' : 'Pop Play', style: BoardText.h2),
                      Text(
                        isKor ? '톡톡 누르면 팡팡!' : 'Tap and pop!',
                        style: BoardText.caption,
                      ),
                    ],
                  ),
                  const Spacer(),
                  _ThemeBadge(theme: _theme, isKor: isKor),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final theme in PopTheme.values)
                    _ThemeChip(
                      theme: theme,
                      isKor: isKor,
                      selected: _theme == theme,
                      onTap: () {
                        setState(() => _theme = theme);
                        _system.clear();
                        _repaint.value++;
                      },
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) => _emit(event.localPosition),
                    onPointerMove: (event) =>
                        _emit(event.localPosition, fromMove: true),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            key: const ValueKey('pop-stage'),
                            painter: PopStagePainter(
                              system: _system,
                              repaint: _repaint,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 14,
                          child: IgnorePointer(
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                      color: BoardColors.line, width: 2),
                                ),
                                child: Text(
                                  isKor
                                      ? '화면을 톡톡 눌러 보세요'
                                      : 'Tap or swipe the screen',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: BoardColors.inkSoft,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_rounded,
                      size: 16, color: BoardColors.inkFaint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isKor
                          ? '쓰다듬으면 방울이 줄줄 따라와요'
                          : 'Swipe to make a stream of bubbles',
                      style: BoardText.caption,
                    ),
                  ),
                  Text(
                    _theme == PopTheme.random
                        ? (isKor ? '매번 새로워요' : 'Always new')
                        : _theme.label(isKor),
                    style: const TextStyle(
                        fontSize: 11.5, color: BoardColors.inkFaint),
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

class _ThemeChip extends StatelessWidget {
  final PopTheme theme;
  final bool isKor;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChip({
    required this.theme,
    required this.isKor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? BoardColors.orange : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? BoardColors.orange : BoardColors.line,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              theme.icon(),
              size: 15,
              color: selected ? Colors.white : BoardColors.inkSoft,
            ),
            const SizedBox(width: 5),
            Text(
              theme.label(isKor),
              style: TextStyle(
                fontSize: 12.5,
                color: selected ? Colors.white : BoardColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeBadge extends StatelessWidget {
  final PopTheme theme;
  final bool isKor;

  const _ThemeBadge({required this.theme, required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: BoardColors.line, width: 2),
      ),
      child: Icon(theme.icon(), size: 20, color: BoardColors.orange),
    );
  }
}
