import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../models/flashcard_model.dart';
import '../providers/flashcard_provider.dart';
import '../services/tts_service.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/photo_image.dart';

/// 사물 카드: 실사 이미지가 카드의 70%를 채우고, 아래 30%에 초대형 단어 + 스피커 + 진행 바.
class FlashcardScreen extends ConsumerStatefulWidget {
  const FlashcardScreen({super.key});

  @override
  ConsumerState<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends ConsumerState<FlashcardScreen>
    with WidgetsBindingObserver {
  late final TtsService _tts = ref.read(ttsServiceProvider);
  Timer? _autoTimer;
  Timer? _speakTimer;
  bool _speaking = false;
  int _lastSpokenIndex = -1;
  bool _showLockHint = false;
  Timer? _lockHintTimer;

  /// 앱이 화면 앞에 있는 동안에만 소리를 낸다.
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(flashcardNotifierProvider.notifier);
      notifier.loadSettings();
      final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
      notifier.ensureItems(categories);
      _speakCurrent();
      _scheduleAuto();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoTimer?.cancel();
    _speakTimer?.cancel();
    _lockHintTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  /// 홈으로 내리거나 화면이 꺼지면 읽던 소리를 즉시 멈추고 자동 넘김도 세운다.
  /// 다시 앞으로 돌아오면 보던 자리에서 자동 넘김을 이어 간다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_foreground) return;
      _foreground = true;
      _scheduleAuto();
      return;
    }
    _foreground = false;
    _autoTimer?.cancel();
    _speakTimer?.cancel();
    _tts.stop();
    if (mounted && _speaking) setState(() => _speaking = false);
  }

  /// 자물쇠를 2초 눌렀을 때만 풀린다.
  void _unlockScreen() {
    ref.read(flashcardNotifierProvider.notifier).setScreenLocked(false);
  }

  /// 잠금 상태라는 것을 부모에게 한 번만 알려 준다.
  void _showLockedHint() {
    _lockHintTimer?.cancel();
    if (!mounted) return;
    setState(() => _showLockHint = true);
    _lockHintTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showLockHint = false);
    });
  }

  FlashcardItem? get _currentItem {
    final state = ref.read(flashcardNotifierProvider);
    if (state.items.isEmpty) return null;
    final index = state.currentIndex.clamp(0, state.items.length - 1);
    return state.items[index];
  }

  Future<void> _speakCurrent({bool force = false}) async {
    if (!_foreground) return;
    final state = ref.read(flashcardNotifierProvider);
    final item = _currentItem;
    if (item == null) return;
    if (!state.isTtsEnabled) return;
    if (!force && _lastSpokenIndex == state.currentIndex) return;
    _lastSpokenIndex = state.currentIndex;

    setState(() => _speaking = true);
    _speakTimer?.cancel();
    _speakTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _speaking = false);
    });

    try {
      await _tts.speak(
        item.wordFor(state.language),
        state.language,
      );
    } catch (_) {
      // TTS를 쓸 수 없는 기기/브라우저에서는 조용히 넘어간다.
    }
  }

  void _scheduleAuto() {
    _autoTimer?.cancel();
    if (!_foreground) return;
    final state = ref.read(flashcardNotifierProvider);
    if (!state.isAutoPlay || state.items.length < 2) return;
    _autoTimer = Timer.periodic(
      Duration(seconds: state.intervalSeconds),
      (_) {
        if (!mounted || !_foreground) return;
        ref.read(flashcardNotifierProvider.notifier).next();
      },
    );
  }

  /// 재생/일시정지. 멈출 때는 읽던 소리까지 같이 멈추고,
  /// 다시 누르면 현재 카드를 읽으며 자동 넘김을 다시 시작한다.
  void _togglePlay() {
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final wasPlaying = ref.read(flashcardNotifierProvider).isAutoPlay;
    notifier.toggleAutoPlay();
    _lastSpokenIndex = -1;
    if (wasPlaying) {
      _autoTimer?.cancel();
      _speakTimer?.cancel();
      _tts.stop();
      if (mounted && _speaking) setState(() => _speaking = false);
    } else {
      _scheduleAuto();
      _speakCurrent(force: true);
    }
  }

  void _toggleFullScreen() {
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    notifier.setFullScreen(!ref.read(flashcardNotifierProvider).isFullScreen);
  }

  void _goNext() {
    ref.read(flashcardNotifierProvider.notifier).next();
  }

  void _goPrevious() {
    ref.read(flashcardNotifierProvider.notifier).previous();
  }

  void _openParentSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _ParentSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(flashcardNotifierProvider);
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final isKor = state.isKor;
    final categoriesAsync = ref.watch(categoriesProvider);
    final core = ref.watch(coreCategoriesProvider);

    ref.listen(categoriesProvider, (previous, next) {
      final data = next.valueOrNull;
      if (data == null) return;
      if (prevOrNullEmpty(previous) || state.items.isEmpty) {
        notifier.ensureItems(data);
        _speakCurrent();
      }
    });

    ref.listen<FlashcardState>(flashcardNotifierProvider, (previous, next) {
      if (previous?.currentIndex != next.currentIndex) {
        _speakCurrent();
      }
      if (previous?.isAutoPlay != next.isAutoPlay ||
          previous?.intervalSeconds != next.intervalSeconds ||
          previous?.isRandom != next.isRandom ||
          previous?.categoryPath != next.categoryPath) {
        _lastSpokenIndex = -1;
        _scheduleAuto();
      }
      if (previous?.isScreenLocked == false && next.isScreenLocked) {
        _showLockedHint();
      }
    });

    final item = _currentItem;
    final total = state.items.length;
    final index = total == 0 ? 0 : state.currentIndex.clamp(0, total - 1);
    final category = _currentCategory(core, state.categoryPath, isKor);

    return PopScope(
      canPop: !state.isScreenLocked,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _showLockedHint();
      },
      child: Scaffold(
        backgroundColor: BoardColors.paper,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  if (!state.isFullScreen)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                      child: Row(
                        children: [
                          CircleButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: isKor ? '뒤로' : 'Back',
                            onTap: () => context.pop(),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BoardText.h2,
                                ),
                                Text(
                                  total == 0
                                      ? (isKor ? '카드를 불러오는 중' : 'Loading cards')
                                      : (isKor
                                          ? '${index + 1} / $total장'
                                          : '${index + 1} / $total cards'),
                                  style: BoardText.caption,
                                ),
                              ],
                            ),
                          ),
                          if (!state.isScreenLocked) ...[
                            LangPill(
                              isKor: isKor,
                              onToggle: notifier.toggleLanguage,
                            ),
                            const SizedBox(width: 8),
                            CircleButton(
                              icon: Icons.tune_rounded,
                              tooltip: isKor ? '부모 설정' : 'Parent settings',
                              onTap: _openParentSettings,
                            ),
                          ],
                        ],
                      ),
                    ),
                  Expanded(
                    child: categoriesAsync.when(
                      loading: () => const _CenteredLoader(),
                      error: (error, _) => _ErrorView(
                        isKor: isKor,
                        onRetry: () => ref.invalidate(categoriesProvider),
                      ),
                      data: (_) {
                        if (item == null) {
                          return _ErrorView(
                            isKor: isKor,
                            onRetry: () => ref.invalidate(categoriesProvider),
                          );
                        }
                        return _CardArea(
                          item: item,
                          index: index,
                          total: total,
                          state: state,
                          speaking: _speaking,
                          locked: state.isScreenLocked,
                          onTapCard: () => _speakCurrent(force: true),
                          onNext: _goNext,
                          onPrevious: _goPrevious,
                          onTogglePlay: _togglePlay,
                          onToggleFullScreen: _toggleFullScreen,
                        );
                      },
                    ),
                  ),
                  if (!state.isFullScreen) ...[
                    const SizedBox(height: 10),
                    _CategoryBar(
                      core: core,
                      isKor: isKor,
                      selectedPath: state.categoryPath,
                      onSelect: (path) {
                        _lastSpokenIndex = -1;
                        notifier.selectCategory(
                          path,
                          categoriesAsync.valueOrNull ?? const [],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
              // 잠금 중에는 아이 손가락이 화면 어디에도 닿지 않도록 전체를 막는다.
              if (state.isScreenLocked) ...[
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    onHorizontalDragUpdate: (_) {},
                    onVerticalDragUpdate: (_) {},
                    child: const SizedBox.expand(),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 14,
                  child: _HoldToUnlockButton(
                    isKor: isKor,
                    onUnlocked: _unlockScreen,
                  ),
                ),
                if (_showLockHint)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 18,
                    child: _LockHintBanner(isKor: isKor),
                  ),
              ],
              // 전체화면 끄기 버튼은 카드 위 재생/최대화 버튼 자리에서 그대로 바뀐다.
              // (잠금 중에는 아이 손가락이 닿지 않도록 카드 버튼 자체가 사라진다.)
            ],
          ),
        ),
      ),
    );
  }

  String _currentCategory(
    List<FlashcardCategory> core,
    String path,
    bool isKor,
  ) {
    for (final c in core) {
      if (c.path == path) return isKor ? c.korName : c.engName;
    }
    final names = AppConstants.coreCategoryNames[path];
    return names == null ? path : (isKor ? names[0] : names[1]);
  }
}

bool prevOrNullEmpty(AsyncValue<List<FlashcardCategory>>? previous) {
  return previous == null || previous.valueOrNull == null;
}

class _CardArea extends StatefulWidget {
  final FlashcardItem item;
  final int index;
  final int total;
  final FlashcardState state;
  final bool speaking;
  final bool locked;
  final VoidCallback onTapCard;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleFullScreen;

  const _CardArea({
    required this.item,
    required this.index,
    required this.total,
    required this.state,
    required this.speaking,
    required this.locked,
    required this.onTapCard,
    required this.onNext,
    required this.onPrevious,
    required this.onTogglePlay,
    required this.onToggleFullScreen,
  });

  @override
  State<_CardArea> createState() => _CardAreaState();
}

class _CardAreaState extends State<_CardArea> {
  int _direction = 1;

  void _handleSwipe(DragEndDetails details) {
    if (widget.locked) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -120) {
      _direction = 1;
      widget.onNext();
    } else if (velocity > 120) {
      _direction = -1;
      widget.onPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth =
            constraints.maxWidth > 620 ? 520.0 : constraints.maxWidth - 32;
        return Center(
          child: SizedBox(
            width: cardWidth,
            height: constraints.maxHeight - 8,
            child: Stack(
              children: [
                GestureDetector(
                  onTap: widget.locked ? null : widget.onTapCard,
                  onHorizontalDragEnd: _handleSwipe,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final offset = Tween<Offset>(
                        begin: Offset(_direction * 0.18, 0),
                        end: Offset.zero,
                      ).animate(animation);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(position: offset, child: child),
                      );
                    },
                    child: _CardFace(
                      key: ValueKey(
                          '${widget.state.categoryPath}-${widget.index}'),
                      item: widget.item,
                      index: widget.index,
                      total: widget.total,
                      state: widget.state,
                      speaking: widget.speaking,
                      onSpeaker: widget.onTapCard,
                      onTogglePlay: widget.onTogglePlay,
                      onToggleFullScreen: widget.onToggleFullScreen,
                      showControls: !widget.locked,
                    ),
                  ),
                ),
                if (widget.total > 1 && !widget.locked) ...[
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _ArrowButton(
                        icon: Icons.chevron_left_rounded,
                        onTap: () {
                          _direction = -1;
                          widget.onPrevious();
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _ArrowButton(
                        icon: Icons.chevron_right_rounded,
                        onTap: () {
                          _direction = 1;
                          widget.onNext();
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CardFace extends StatelessWidget {
  final FlashcardItem item;
  final int index;
  final int total;
  final FlashcardState state;
  final bool speaking;
  final VoidCallback onSpeaker;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleFullScreen;
  final bool showControls;

  const _CardFace({
    super.key,
    required this.item,
    required this.index,
    required this.total,
    required this.state,
    required this.speaking,
    required this.onSpeaker,
    required this.onTogglePlay,
    required this.onToggleFullScreen,
    this.showControls = true,
  });

  @override
  Widget build(BuildContext context) {
    final word = item.wordFor(state.language);
    return Container(
      decoration: const BoxDecoration(
        color: BoardColors.card,
        borderRadius: BorderRadius.all(Radius.circular(34)),
        border: Border.fromBorderSide(
          BorderSide(color: BoardColors.line, width: 2),
        ),
        boxShadow: [
          BoxShadow(color: BoardColors.line, offset: Offset(0, 5)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            flex: 7,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: BoardColors.apricot.withValues(alpha: 0.35),
                  child: PhotoImage(url: item.image),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: BoardColors.inkSoft,
                      ),
                    ),
                  ),
                ),
                // 카드 위에서 바로 누르는 재생/일시정지와 최대화 버튼.
                if (showControls)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Row(
                      children: [
                        _CardAction(
                          icon: state.isAutoPlay
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          tooltip: state.isAutoPlay
                              ? (state.isKor ? '일시정지' : 'Pause')
                              : (state.isKor ? '재생' : 'Play'),
                          onTap: onTogglePlay,
                        ),
                        const SizedBox(width: 8),
                        _CardAction(
                          icon: state.isFullScreen
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                          tooltip: state.isFullScreen
                              ? (state.isKor ? '전체화면 끄기' : 'Exit fullscreen')
                              : (state.isKor ? '화면 꽉 채우기' : 'Fullscreen'),
                          onTap: onToggleFullScreen,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: LayoutBuilder(
              builder: (context, box) {
                final wordSize =
                    (box.maxHeight * 0.68).clamp(36.0, 92.0).toDouble();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 200),
                                opacity: state.hideWord ? 0 : 1,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    word,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: wordSize,
                                      height: 1.1,
                                      color: BoardColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SpeakerButton(
                              size: 46,
                              busy: speaking,
                              onTap: onSpeaker,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      _ProgressBar(
                        value: total == 0 ? 0 : (index + 1) / total,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;

  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: BoardColors.line)),
            FractionallySizedBox(
              widthFactor: value.clamp(0, 1),
              child: const ColoredBox(color: BoardColors.orange),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(color: BoardColors.line, width: 1.5),
        ),
        child: Icon(icon, size: 22, color: BoardColors.inkSoft),
      ),
    );
  }
}

/// 카드 위에 얹는 작은 흰 버튼(재생/일시정지, 최대화).
class _CardAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CardAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              border: Border.all(color: BoardColors.line, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: BoardColors.ink.withValues(alpha: 0.12),
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, size: 24, color: BoardColors.ink),
          ),
        ),
      ),
    );
  }
}

/// 카드 화면 하단 카테고리 바.
/// 다음 칩이 살짝 걸치게 두고, 오른쪽에 흐림과 화살표를 띄워 더 있다는 걸 알린다.
class _CategoryBar extends StatefulWidget {
  final List<FlashcardCategory> core;
  final bool isKor;
  final String selectedPath;
  final ValueChanged<String> onSelect;

  const _CategoryBar({
    required this.core,
    required this.isKor,
    required this.selectedPath,
    required this.onSelect,
  });

  @override
  State<_CategoryBar> createState() => _CategoryBarState();
}

class _CategoryBarState extends State<_CategoryBar> {
  final ScrollController _controller = ScrollController();
  bool _moreRight = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncHint);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncHint());
  }

  @override
  void didUpdateWidget(covariant _CategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.core.length != widget.core.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncHint());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncHint() {
    if (!mounted) return;
    final more = _controller.hasClients &&
        _controller.position.maxScrollExtent - _controller.position.pixels > 4;
    if (more != _moreRight) setState(() => _moreRight = more);
  }

  void _scrollRight() {
    if (!_controller.hasClients) return;
    final target = (_controller.position.pixels + 152).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: Stack(
        children: [
          ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16, right: 34),
            itemCount: widget.core.length,
            separatorBuilder: (_, __) => const SizedBox(width: 4),
            itemBuilder: (context, i) {
              final c = widget.core[i];
              final tint = Color(
                AppConstants.coreCategoryTints[c.path] ?? 0xFFFFF0DC,
              );
              return CategoryChip(
                label: widget.isKor
                    ? c.korName
                    : (AppConstants.englishShortNames[c.path] ?? c.engName),
                tint: tint,
                selected: c.path == widget.selectedPath,
                size: 72,
                onTap: () => widget.onSelect(c.path),
                thumbnail: c.items.isEmpty
                    ? null
                    : PhotoImage(url: c.items.first.image, fit: BoxFit.cover),
              );
            },
          ),
          if (_moreRight) ...[
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 48,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        BoardColors.paper.withValues(alpha: 0),
                        BoardColors.paper.withValues(alpha: 0.92),
                        BoardColors.paper,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 26,
              right: 2,
              child: Center(
                child: GestureDetector(
                  key: const ValueKey('category-scroll-hint'),
                  onTap: _scrollRight,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      shape: BoxShape.circle,
                      border: Border.all(color: BoardColors.line, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: BoardColors.orangeDeep,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CenteredLoader extends StatelessWidget {
  const _CenteredLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: BoardColors.orange,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final bool isKor;
  final VoidCallback onRetry;

  const _ErrorView({required this.isKor, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 40, color: BoardColors.inkFaint),
            const SizedBox(height: 12),
            Text(
              isKor ? '카드를 불러오지 못했어요' : "Couldn't load the cards",
              style: BoardText.title,
            ),
            const SizedBox(height: 4),
            Text(
              isKor
                  ? '인터넷 연결을 확인하고 다시 시도해 주세요'
                  : 'Check the connection and try again',
              textAlign: TextAlign.center,
              style: BoardText.caption,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onRetry,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: BoardColors.orange,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isKor ? '다시 불러오기' : 'Try again',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 부모 설정 바텀시트: 아이 모드(화면 잠금·전체화면), 카드 넘김, 글자와 소리.
class _ParentSettingsSheet extends ConsumerWidget {
  const _ParentSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(flashcardNotifierProvider);
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
    final isKor = state.isKor;

    void close() => Navigator.of(context).pop();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: BoardColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: BoardColors.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isKor ? '부모 설정' : 'Parent settings',
                    style: BoardText.h2,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isKor
                        ? '아이에게 맞게 카드를 조절해 주세요'
                        : 'Tune the cards for your child',
                    style: BoardText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel(isKor ? '아이 모드' : 'Child mode'),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.lock_rounded,
                              tint: BoardColors.apricot,
                              title: isKor ? '화면 터치 잠금' : 'Touch lock',
                              subtitle: isKor
                                  ? '자물쇠를 2초 누르면 풀려요'
                                  : 'Hold the lock 2s to unlock',
                              onTap: () {
                                notifier.setScreenLocked(true);
                                close();
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.fullscreen_rounded,
                              tint: BoardColors.sky,
                              title: isKor ? '전체화면 모드' : 'Fullscreen',
                              subtitle: isKor
                                  ? '메뉴를 숨기고 그림에 집중'
                                  : 'Hide menus, just the picture',
                              onTap: () {
                                notifier.setFullScreen(true);
                                close();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _SectionLabel(isKor ? '카드 넘김' : 'Card flow'),
                    _SettingsGroup(
                      children: [
                        _SwitchRow(
                          label: isKor ? '자동 넘김' : 'Auto play',
                          value: state.isAutoPlay,
                          onChanged: (_) => notifier.toggleAutoPlay(),
                        ),
                        const _GroupDivider(),
                        _IntervalRow(
                          isKor: isKor,
                          value: state.intervalSeconds,
                          enabled: state.isAutoPlay,
                          onChanged: notifier.setInterval,
                        ),
                        const _GroupDivider(),
                        _SwitchRow(
                          label: isKor ? '카드 섞기' : 'Shuffle',
                          value: state.isRandom,
                          onChanged: (_) => notifier.toggleRandom(categories),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionLabel(isKor ? '글자와 소리' : 'Word & sound'),
                    _SettingsGroup(
                      children: [
                        _SwitchRow(
                          label: isKor ? '글자 숨기기' : 'Hide the word',
                          subtitle: isKor
                              ? '그림만 보여 주고 단어는 가려요'
                              : 'Show the picture only',
                          value: state.hideWord,
                          onChanged: (_) => notifier.toggleHideWord(),
                        ),
                        const _GroupDivider(),
                        _SwitchRow(
                          label: isKor ? '발음 소리' : 'Voice',
                          subtitle: isKor
                              ? '카드를 누르면 단어를 읽어 줘요'
                              : 'Tap the card to hear the word',
                          value: state.isTtsEnabled,
                          onChanged: (_) => notifier.toggleTts(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: GestureDetector(
                onTap: close,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: BoardColors.ink,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    isKor ? '닫기' : 'Close',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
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

/// 설정 묶음 위에 붙는 작은 제목.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: BoardColors.inkSoft,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// 흰 종이 카드 하나에 설정 줄을 묶는다.
class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoardTheme.surface(radius: 20),
      child: Column(children: children),
    );
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: BoardColors.line);
  }
}

/// 화면 잠금 / 전체화면처럼 누르면 바로 실행되는 모드 카드.
class _ModeCard extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 14),
          decoration: BoardTheme.surface(radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: BoardColors.ink),
              ),
              const SizedBox(height: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.2,
                  color: BoardColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  color: BoardColors.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: BoardText.title.copyWith(fontSize: 15.5)),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.3,
                      color: BoardColors.inkFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: BoardColors.orange,
            inactiveTrackColor: BoardColors.line,
            inactiveThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _IntervalRow extends StatelessWidget {
  final bool isKor;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const _IntervalRow({
    required this.isKor,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isKor ? '넘김 간격' : 'Interval',
              style: BoardText.title.copyWith(
                fontSize: 15.5,
                color: enabled ? BoardColors.ink : BoardColors.inkFaint,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoardTheme.surface(radius: 999, shadow: false),
            child: Row(
              children: [
                for (final sec in [3, 5, 8])
                  GestureDetector(
                    onTap: enabled ? () => onChanged(sec) : null,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: value == sec
                            ? BoardColors.orange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isKor ? '$sec초' : '${sec}s',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: value == sec
                              ? Colors.white
                              : (enabled
                                  ? BoardColors.inkSoft
                                  : BoardColors.inkFaint),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 잠긴 화면 위에 남는 유일한 버튼. 2초 동안 누르고 있어야 풀린다.
class _HoldToUnlockButton extends StatefulWidget {
  final bool isKor;
  final VoidCallback onUnlocked;

  const _HoldToUnlockButton({required this.isKor, required this.onUnlocked});

  @override
  State<_HoldToUnlockButton> createState() => _HoldToUnlockButtonState();
}

class _HoldToUnlockButtonState extends State<_HoldToUnlockButton>
    with SingleTickerProviderStateMixin {
  static const Duration _holdDuration = Duration(seconds: 2);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _holdDuration,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onUnlocked();
    });

  bool _holding = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startHold() {
    if (_holding) return;
    setState(() => _holding = true);
    _controller.forward(from: 0);
  }

  void _endHold() {
    if (_controller.value >= 1) return;
    setState(() => _holding = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _endHold(),
      onTapCancel: _endHold,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.value;
          final label = progress > 0
              ? (widget.isKor ? '계속 누르세요' : 'Keep holding')
              : (widget.isKor ? '2초 눌러 해제' : 'Hold 2s');
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 4,
                        color: BoardColors.orange,
                        backgroundColor: BoardColors.card,
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: BoardColors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: BoardColors.line),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: BoardColors.inkSoft,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 잠금이 켜졌다는 것을 부모에게 잠깐 알려 주는 안내 띠.
class _LockHintBanner extends StatelessWidget {
  final bool isKor;

  const _LockHintBanner({required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BoardColors.line, width: 2),
        boxShadow: [
          BoxShadow(
            color: BoardColors.ink.withValues(alpha: 0.06),
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock_rounded,
              size: 16, color: BoardColors.orangeDeep),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isKor
                  ? '화면 잠금 중 · 자물쇠를 2초 누르면 풀려요'
                  : 'Screen locked · hold the lock for 2s',
              style: const TextStyle(fontSize: 12, color: BoardColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}
