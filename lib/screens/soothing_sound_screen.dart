import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcard_provider.dart';
import '../services/sound_service.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/peekaboo_art.dart';

enum SoothingSound { shush, rain, musicBox, heartbeat }

extension SoothingSoundInfo on SoothingSound {
  String asset() => switch (this) {
        SoothingSound.shush => 'assets/sounds/shush.wav',
        SoothingSound.rain => 'assets/sounds/rain.wav',
        SoothingSound.musicBox => 'assets/sounds/musicbox.wav',
        SoothingSound.heartbeat => 'assets/sounds/heartbeat.wav',
      };

  String title(bool isKor) => switch (this) {
        SoothingSound.shush => isKor ? '쉬~ 소리' : 'Shush',
        SoothingSound.rain => isKor ? '부드러운 빗소리' : 'Soft rain',
        SoothingSound.musicBox => isKor ? '오르골 자장가' : 'Music box',
        SoothingSound.heartbeat => isKor ? '엄마 심장박동' : "Mom's heartbeat",
      };

  String subtitle(bool isKor) => switch (this) {
        SoothingSound.shush => isKor ? '자궁 속처럼 포근하게' : 'Womb-like hush',
        SoothingSound.rain => isKor ? '잔잔히 내리는 비' : 'Gentle rainfall',
        SoothingSound.musicBox => isKor ? '천천히 흔들리는 자장가' : 'Slow lullaby',
        SoothingSound.heartbeat => isKor ? '쿵·쿵, 60번의 안심' : '60 bpm comfort',
      };

  Color tint() => switch (this) {
        SoothingSound.shush => BoardColors.sky,
        SoothingSound.rain => BoardColors.mint,
        SoothingSound.musicBox => BoardColors.lilac,
        SoothingSound.heartbeat => BoardColors.peach,
      };

  Color deep() => switch (this) {
        SoothingSound.shush => BoardColors.skyDeep,
        SoothingSound.rain => BoardColors.mintDeep,
        SoothingSound.musicBox => const Color(0xFFB9A9EF),
        SoothingSound.heartbeat => const Color(0xFFF0A79A),
      };

  SoothingGlyph glyph() => switch (this) {
        SoothingSound.shush => SoothingGlyph.shush,
        SoothingSound.rain => SoothingGlyph.rain,
        SoothingSound.musicBox => SoothingGlyph.musicBox,
        SoothingSound.heartbeat => SoothingGlyph.heartbeat,
      };
}

/// ③ 아기 달래기 소리 (0~24개월)
/// 자궁 소리·빗소리·오르골·심장박동을 타이머와 수면 모드와 함께 들려준다.
class SoothingSoundScreen extends ConsumerStatefulWidget {
  const SoothingSoundScreen({super.key});

  @override
  ConsumerState<SoothingSoundScreen> createState() =>
      _SoothingSoundScreenState();
}

class _SoothingSoundScreenState extends ConsumerState<SoothingSoundScreen> {
  late final LoopSoundPlayer _player;

  SoothingSound? _playing;
  int _limitMinutes = 0; // 0이면 계속
  Duration? _remaining;
  Timer? _tick;
  bool _dim = false;

  @override
  void initState() {
    super.initState();
    _player = ref.read(loopSoundPlayerProvider);
  }

  @override
  void dispose() {
    _tick?.cancel();
    unawaited(_player.stop());
    super.dispose();
  }

  void _startTicker() {
    _tick?.cancel();
    if (_remaining == null) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _remaining! - const Duration(seconds: 1);
      if (left <= Duration.zero) {
        _stop();
        return;
      }
      setState(() => _remaining = left);
    });
  }

  Future<void> _play(SoothingSound sound) async {
    if (_playing == sound) {
      await _stop();
      return;
    }
    setState(() {
      _playing = sound;
      _remaining = _limitMinutes == 0 ? null : Duration(minutes: _limitMinutes);
    });
    _startTicker();
    await _player.playLoop(sound.asset());
  }

  Future<void> _stop() async {
    _tick?.cancel();
    _tick = null;
    setState(() {
      _playing = null;
      _remaining = null;
    });
    await _player.stop();
  }

  void _setLimit(int minutes) {
    setState(() {
      _limitMinutes = minutes;
      if (_playing != null) {
        _remaining = minutes == 0 ? null : Duration(minutes: minutes);
      }
    });
    _startTicker();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isKor = ref.watch(flashcardNotifierProvider).isKor;
    final playing = _playing;

    return Scaffold(
      backgroundColor: playing != null
          ? Color.alphaBlend(
              playing.tint().withValues(alpha: 0.35), BoardColors.paper)
          : BoardColors.paper,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      CircleButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: isKor ? '뒤로' : 'Back',
                        onTap: () async {
                          await _stop();
                          if (context.mounted) context.pop();
                        },
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isKor ? '달래기 소리' : 'Soothing Sounds',
                              style: BoardText.h2),
                          Text(
                            isKor ? '잠들기 전 마음을 가라앉혀요' : 'Settle down for sleep',
                            style: BoardText.caption,
                          ),
                        ],
                      ),
                      const Spacer(),
                      CircleButton(
                        icon: _dim
                            ? Icons.brightness_5_rounded
                            : Icons.brightness_3_rounded,
                        tooltip: isKor ? '화면 어둡게' : 'Sleep mode',
                        background: _dim ? BoardColors.ink : Colors.white,
                        iconColor: _dim ? Colors.white : BoardColors.ink,
                        onTap: () => setState(() => _dim = !_dim),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _SoundCard(
                                  sound: SoothingSound.shush,
                                  isKor: isKor,
                                  playing: _playing == SoothingSound.shush,
                                  onTap: () => _play(SoothingSound.shush),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SoundCard(
                                  sound: SoothingSound.rain,
                                  isKor: isKor,
                                  playing: _playing == SoothingSound.rain,
                                  onTap: () => _play(SoothingSound.rain),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _SoundCard(
                                  sound: SoothingSound.musicBox,
                                  isKor: isKor,
                                  playing: _playing == SoothingSound.musicBox,
                                  onTap: () => _play(SoothingSound.musicBox),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SoundCard(
                                  sound: SoothingSound.heartbeat,
                                  isKor: isKor,
                                  playing: _playing == SoothingSound.heartbeat,
                                  onTap: () => _play(SoothingSound.heartbeat),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            for (final option in const [0, 15, 30]) ...[
                              _TimerChip(
                                label: option == 0
                                    ? (isKor ? '계속' : 'Always')
                                    : (isKor ? '$option분' : '$option min'),
                                selected: _limitMinutes == option,
                                onTap: () => _setLimit(option),
                              ),
                              const SizedBox(width: 8),
                            ],
                            const Spacer(),
                            if (_remaining != null)
                              Text(
                                '${isKor ? '남은 시간' : 'Left'} ${_fmt(_remaining!)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: BoardColors.inkSoft,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _NowPlayingPanel(
                          isKor: isKor,
                          playing: _playing,
                          onStop: _stop,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isKor
                              ? '소리는 화면을 나가면 멈춰요. 아기가 잠들면 정지 버튼을 눌러 주세요.'
                              : 'Sound stops when you leave this screen.',
                          textAlign: TextAlign.center,
                          style: BoardText.caption,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // 수면 모드: 화면을 어둡게 덮고, 누르면 다시 밝아진다.
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_dim,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: _dim ? 1 : 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _dim = false),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.78),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              playing?.title(isKor) ?? '',
                              style: const TextStyle(
                                fontSize: 20,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isKor ? '화면을 누르면 밝아져요' : 'Tap to brighten',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white38,
                              ),
                            ),
                            const SizedBox(height: 26),
                            if (playing != null)
                              _StopButton(
                                key: const ValueKey('soothing-stop-dim'),
                                isKor: isKor,
                                dark: true,
                                onTap: _stop,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundCard extends StatelessWidget {
  final SoothingSound sound;
  final bool isKor;
  final bool playing;
  final VoidCallback onTap;

  const _SoundCard({
    required this.sound,
    required this.isKor,
    required this.playing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(
          color: playing
              ? Color.alphaBlend(
                  sound.tint().withValues(alpha: 0.9), Colors.white)
              : Color.alphaBlend(
                  sound.tint().withValues(alpha: 0.4), Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: playing ? sound.deep() : BoardColors.line,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: playing
                  ? sound.deep().withValues(alpha: 0.55)
                  : BoardColors.ink.withValues(alpha: 0.05),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: CustomPaint(
                    painter: SoothingGlyphPainter(
                      kind: sound.glyph(),
                      color: BoardColors.ink,
                    ),
                  ),
                ),
                const Spacer(),
                if (playing)
                  const _PlayingBars()
                else
                  const Icon(Icons.play_arrow_rounded,
                      size: 22, color: BoardColors.inkFaint),
              ],
            ),
            const Spacer(),
            _WaveBars(color: sound.deep()),
            const Spacer(),
            Text(
              sound.title(isKor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, color: BoardColors.ink),
            ),
            const SizedBox(height: 2),
            Text(
              sound.subtitle(isKor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11.5, color: BoardColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// 카드 가운데에 놓는 옅은 소리 물결 장식.
class _WaveBars extends StatelessWidget {
  final Color color;

  const _WaveBars({required this.color});

  static const List<double> _heights = [10, 20, 30, 18, 26, 14, 22, 12];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final height in _heights)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: 5,
            height: height,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

/// 재생 중임을 보여 주는 작은 막대 세 개.
class _PlayingBars extends StatefulWidget {
  const _PlayingBars();

  @override
  State<_PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<_PlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.only(left: 3),
                width: 4,
                height: 6 +
                    (10 *
                        (0.5 +
                            0.5 *
                                math.sin(_controller.value * math.pi * 2 +
                                    i * 1.2))),
                decoration: BoxDecoration(
                  color: BoardColors.orange,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TimerChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimerChip({
    required this.label,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? BoardColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? BoardColors.ink : BoardColors.line,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: selected ? Colors.white : BoardColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _NowPlayingPanel extends StatelessWidget {
  final bool isKor;
  final SoothingSound? playing;
  final VoidCallback onStop;

  const _NowPlayingPanel({
    required this.isKor,
    required this.playing,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final sound = playing;
    if (sound == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoardTheme.surface(radius: 24),
        child: Row(
          children: [
            const Icon(Icons.volume_up_rounded,
                size: 20, color: BoardColors.inkFaint),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isKor ? '카드를 눌러 소리를 켜 보세요' : 'Tap a card to play',
                style:
                    const TextStyle(fontSize: 14, color: BoardColors.inkSoft),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoardTheme.surface(
        color: Colors.white,
        radius: 24,
        borderColor: sound.tint(),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: sound.tint().withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(8),
            child: CustomPaint(
              painter: SoothingGlyphPainter(
                kind: sound.glyph(),
                color: BoardColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isKor ? '재생 중' : 'Now playing',
                  style: const TextStyle(
                      fontSize: 11.5, color: BoardColors.inkFaint),
                ),
                Text(sound.title(isKor), style: BoardText.title),
              ],
            ),
          ),
          _StopButton(
            key: const ValueKey('soothing-stop'),
            isKor: isKor,
            onTap: onStop,
          ),
        ],
      ),
    );
  }
}

class _StopButton extends StatelessWidget {
  final bool isKor;
  final bool dark;
  final VoidCallback onTap;

  const _StopButton({
    super.key,
    required this.isKor,
    required this.onTap,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: dark ? Colors.white : BoardColors.orange,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: dark
                  ? Colors.black26
                  : BoardColors.orangeDeep.withValues(alpha: 0.9),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.stop_rounded,
                size: 18, color: dark ? BoardColors.ink : Colors.white),
            const SizedBox(width: 6),
            Text(
              isKor ? '정지' : 'Stop',
              style: TextStyle(
                fontSize: 14,
                color: dark ? BoardColors.ink : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
