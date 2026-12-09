import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/flashcard_model.dart';
import '../providers/flashcard_provider.dart';
import '../services/quiz_builder.dart';
import '../services/tts_service.dart';
import '../theme/board_theme.dart';
import '../widgets/board_widgets.dart';
import '../widgets/photo_image.dart';

/// 그림 찾기: 큰 실사 그림 2장(설정으로 3장) 중 소리를 듣고 고른다.
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const int _questionCount = 10;

  late final AnimationController _shake;
  late final TtsService _tts = ref.read(ttsServiceProvider);
  Timer? _nextTimer;

  /// 앱이 화면 앞에 있는 동안에만 소리를 낸다.
  bool _foreground = true;

  List<QuizQuestion> _questions = const [];
  int _index = 0;
  int _correct = 0;
  int? _selectedOption;
  int? _wrongOption;
  bool _answeredCorrectly = false;
  bool _finished = false;
  bool _built = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
      if (categories.isNotEmpty) _start(categories);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nextTimer?.cancel();
    _shake.dispose();
    _tts.stop();
    super.dispose();
  }

  /// 백그라운드로 내리거나 화면이 꺼지면 읽던 질문을 멈추고,
  /// 돌아오면 지금 문제를 다시 읽어 준다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_foreground) return;
      _foreground = true;
      if (!_finished && _questions.isNotEmpty && _selectedOption == null) {
        _speakPrompt();
      }
      return;
    }
    _foreground = false;
    _tts.stop();
  }

  FlashcardState get _state => ref.read(flashcardNotifierProvider);

  void _start(List<FlashcardCategory> categories) {
    final optionCount = ref.read(flashcardNotifierProvider).quizOptionCount;
    final questions = buildQuiz(
      categories: pickCoreCategories(categories),
      optionCount: optionCount,
      questionCount: _questionCount,
    );
    setState(() {
      _questions = questions;
      _index = 0;
      _correct = 0;
      _selectedOption = null;
      _wrongOption = null;
      _answeredCorrectly = false;
      _finished = questions.isEmpty;
      _built = true;
    });
    if (questions.isNotEmpty) _speakPrompt();
  }

  void _restart() {
    final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
    _start(categories);
  }

  void _speakPrompt() {
    if (!_foreground || _questions.isEmpty) return;
    final item = _questions[_index].answer;
    final language = _state.language;
    try {
      _tts.speak(quizPrompt(item, language), language);
    } catch (_) {
      // 소리를 낼 수 없는 환경에서도 문제는 계속 진행된다.
    }
  }

  void _tapOption(int optionIndex) {
    if (_selectedOption != null) return;
    final question = _questions[_index];
    final tapped = question.options[optionIndex];
    final isCorrect = tapped.korWord == question.answer.korWord;

    if (isCorrect) {
      setState(() {
        _selectedOption = optionIndex;
        _answeredCorrectly = true;
        _correct += 1;
      });
      final language = _state.language;
      try {
        _tts.speak(
          language == 'kor' ? '정답이야! 잘했어' : 'Yes! Well done',
          language,
        );
      } catch (_) {}
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 1300), () {
        if (!mounted) return;
        _goNext();
      });
    } else {
      setState(() {
        _wrongOption = optionIndex;
      });
      _shake.forward(from: 0);
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _wrongOption = null);
      });
    }
  }

  void _goNext() {
    if (_index + 1 >= _questions.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _index += 1;
      _selectedOption = null;
      _wrongOption = null;
      _answeredCorrectly = false;
    });
    _speakPrompt();
  }

  void _openOptionSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _QuizSettingsSheet(),
    );
  }

  /// 부모 설정에서 보기 수를 바꾸면 지금 풀던 문제부터 바로 바뀐다.
  /// (정답도 문제 순서도 그대로 두고 보기만 다시 섞는다.)
  void _applyOptionCount(int count) {
    if (_questions.isEmpty) return;
    final categories = ref.read(categoriesProvider).valueOrNull ?? const [];
    final resized = resizeQuizOptions(
      questions: _questions,
      categories: pickCoreCategories(categories),
      optionCount: count,
    );
    setState(() {
      _questions = resized;
      _selectedOption = null;
      _wrongOption = null;
      _answeredCorrectly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(flashcardNotifierProvider);
    final isKor = state.isKor;
    final categoriesAsync = ref.watch(categoriesProvider);

    ref.listen(categoriesProvider, (previous, next) {
      final data = next.valueOrNull;
      if (data == null) return;
      if (!_built) _start(data);
    });

    ref.listen<FlashcardState>(flashcardNotifierProvider, (previous, next) {
      if (previous?.quizOptionCount != next.quizOptionCount) {
        _applyOptionCount(next.quizOptionCount);
      }
    });

    return Scaffold(
      backgroundColor: BoardColors.paper,
      body: SafeArea(
        bottom: false,
        child: categoriesAsync.when(
          loading: () => _QuizLoading(isKor: isKor),
          error: (_, __) => _QuizError(isKor: isKor),
          data: (categories) {
            if (!_built) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_built) _start(categories);
              });
              return _QuizLoading(isKor: isKor);
            }
            if (!_finished && _questions.isEmpty) {
              return _QuizError(isKor: isKor);
            }
            return Column(
              children: [
                _TopBar(
                  isKor: isKor,
                  index: _index,
                  total: _questions.length,
                  onBack: () => context.pop(),
                  onSettings: _openOptionSettings,
                ),
                Expanded(
                  child: _finished
                      ? _ResultView(
                          isKor: isKor,
                          correct: _correct,
                          total: _questions.length,
                          onRetry: _restart,
                          onHome: () => context.go('/'),
                        )
                      : _buildPlaying(isKor),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlaying(bool isKor) {
    final question = _questions[_index];
    final prompt = quizPrompt(question.answer, _state.language);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      child: Column(
        children: [
          _PromptBlock(
            prompt: prompt,
            word: question.answer.wordFor(_state.language),
            isKor: isKor,
            onReplay: _speakPrompt,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedBuilder(
              animation: _shake,
              builder: (context, _) {
                final t = _shake.value;
                return Column(
                  children: [
                    for (var i = 0; i < question.options.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Expanded(
                        child: _PictureOption(
                          item: question.options[i],
                          language: _state.language,
                          selected: _selectedOption == i,
                          isWrong: _wrongOption == i,
                          shimmer: _answeredCorrectly && _selectedOption == i,
                          shakeOffset: _wrongOption == i
                              ? math.sin(t * math.pi * 6) * 9 * (1 - t)
                              : 0,
                          onTap: () => _tapOption(i),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_questions.length, (i) {
                final done = i < _index;
                final current = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: current ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: current
                        ? BoardColors.orange
                        : (done
                            ? BoardColors.orange.withValues(alpha: 0.35)
                            : BoardColors.line),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool isKor;
  final int index;
  final int total;
  final VoidCallback onBack;
  final VoidCallback onSettings;

  const _TopBar({
    required this.isKor,
    required this.index,
    required this.total,
    required this.onBack,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      child: Row(
        children: [
          CircleButton(
            icon: Icons.arrow_back_rounded,
            tooltip: isKor ? '뒤로' : 'Back',
            onTap: onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isKor ? '그림 찾기' : 'Find the Picture', style: BoardText.h2),
                Text(
                  isKor
                      ? '${index + 1} / $total 문제'
                      : 'Question ${index + 1} of $total',
                  style: BoardText.caption,
                ),
              ],
            ),
          ),
          Container(
            width: 52,
            height: 8,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: BoardColors.line,
              borderRadius: BorderRadius.circular(99),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor:
                  total == 0 ? 0 : ((index + 1) / total).clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: BoardColors.orange,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleButton(
            icon: Icons.tune_rounded,
            tooltip: isKor ? '부모 설정' : 'Parent settings',
            onTap: onSettings,
          ),
        ],
      ),
    );
  }
}

class _PromptBlock extends StatelessWidget {
  final String prompt;
  final String word;
  final bool isKor;
  final VoidCallback onReplay;

  /// 질문 글자는 크게(30sp), 찾을 단어는 포인트 컬러로 강조한다.
  static const double _fontSize = 30;
  static const TextStyle _base = TextStyle(
    fontSize: _fontSize,
    height: 1.24,
    color: BoardColors.ink,
    letterSpacing: -0.5,
  );
  static const TextStyle _accent = TextStyle(
    fontSize: _fontSize,
    height: 1.24,
    color: BoardColors.orange,
    letterSpacing: -0.5,
  );

  const _PromptBlock({
    required this.prompt,
    required this.word,
    required this.isKor,
    required this.onReplay,
  });

  /// "키위는 어디 있을까?"에서 "키위"만 주황색으로 칠한다.
  List<TextSpan> _spans() {
    if (word.isEmpty) return [TextSpan(text: prompt, style: _base)];
    final index = prompt.toLowerCase().indexOf(word.toLowerCase());
    if (index < 0) return [TextSpan(text: prompt, style: _base)];
    final end = index + word.length;
    return [
      if (index > 0) TextSpan(text: prompt.substring(0, index), style: _base),
      TextSpan(text: prompt.substring(index, end), style: _accent),
      if (end < prompt.length)
        TextSpan(text: prompt.substring(end), style: _base),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(children: _spans()),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        _ReplayButton(isKor: isKor, onTap: onReplay),
      ],
    );
  }
}

/// 큼직한 스피커 + '다시 듣기' 라벨. 질문 글자와 겹치지 않게 한 칸을 따로 쓴다.
class _ReplayButton extends StatelessWidget {
  final bool isKor;
  final VoidCallback onTap;

  const _ReplayButton({required this.isKor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: BoardColors.apricot,
              shape: BoxShape.circle,
              border: Border.all(color: BoardColors.apricotDeep, width: 2),
            ),
            child: const Icon(
              Icons.volume_up_rounded,
              size: 28,
              color: BoardColors.orangeDeep,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isKor ? '다시 듣기' : 'Replay',
            style: const TextStyle(
              fontSize: 11,
              color: BoardColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _PictureOption extends StatelessWidget {
  final FlashcardItem item;
  final String language;
  final bool selected;
  final bool isWrong;
  final bool shimmer;
  final double shakeOffset;
  final VoidCallback onTap;

  const _PictureOption({
    required this.item,
    required this.language,
    required this.selected,
    required this.isWrong,
    required this.shimmer,
    required this.shakeOffset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? BoardColors.orange
        : (isWrong ? BoardColors.red : BoardColors.line);
    return Transform.translate(
      offset: Offset(shakeOffset, 0),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: BoardColors.card,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: borderColor,
              width: selected || isWrong ? 4 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: BoardColors.ink.withValues(alpha: 0.05),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PhotoImage(url: item.image),
              if (shimmer) const ColoredBox(color: Color(0x33FFFFFF)),
              if (shimmer) const _SparkleBurst(),
              if (selected)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: BoardColors.orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 20, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 정답 순간 카드 위에 퍼지는 작은 반짝이들.
class _SparkleBurst extends StatelessWidget {
  const _SparkleBurst();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        builder: (context, t, _) {
          return CustomPaint(
            painter: _SparklePainter(progress: t),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  final double progress;

  _SparklePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(7);
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 12; i++) {
      final angle = rng.nextDouble() * math.pi * 2;
      final distance =
          (0.15 + rng.nextDouble() * 0.35) * size.shortestSide * progress;
      final p = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      final r = (3 + rng.nextDouble() * 4) * (1 - progress * 0.6);
      final paint = Paint()
        ..color = (i.isEven ? BoardColors.yellow : Colors.white)
            .withValues(alpha: (1 - progress).clamp(0, 1));
      canvas.drawCircle(p, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _ResultView extends StatelessWidget {
  final bool isKor;
  final int correct;
  final int total;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  const _ResultView({
    required this.isKor,
    required this.correct,
    required this.total,
    required this.onRetry,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : correct / total;
    final message = ratio >= 0.8
        ? (isKor ? '정말 잘했어요!' : 'Amazing job!')
        : ratio >= 0.5
            ? (isKor ? '잘하고 있어요!' : 'Nice work!')
            : (isKor ? '한 번 더 해 볼까요?' : 'Let\'s try again!');

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: const BoxDecoration(
              color: BoardColors.apricot,
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(6),
            child: Image.asset(
              'assets/images/bear_character.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.pets, size: 60, color: BoardColors.orange),
            ),
          ),
          const SizedBox(height: 18),
          Text(message, style: BoardText.h1),
          const SizedBox(height: 6),
          Text(
            isKor ? '$total문제 중 $correct개를 찾았어요' : 'Found $correct of $total',
            style: BoardText.body,
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = ratio >= (i + 1) / 5 - 0.001;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Icon(
                  filled ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 32,
                  color: filled ? BoardColors.yellow : BoardColors.line,
                ),
              );
            }),
          ),
          const SizedBox(height: 26),
          GestureDetector(
            onTap: onRetry,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: BoardColors.orange,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                      color: BoardColors.orangeDeep, offset: Offset(0, 3)),
                ],
              ),
              child: Text(
                isKor ? '한 번 더' : 'Play again',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onHome,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoardTheme.surface(radius: 18),
              child: Text(
                isKor ? '홈으로' : 'Home',
                textAlign: TextAlign.center,
                style: BoardText.title,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizSettingsSheet extends ConsumerWidget {
  const _QuizSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(flashcardNotifierProvider);
    final notifier = ref.read(flashcardNotifierProvider.notifier);
    final isKor = state.isKor;

    return Container(
      decoration: const BoxDecoration(
        color: BoardColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: BoardColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(isKor ? '부모 설정' : 'Parent settings', style: BoardText.h2),
            const SizedBox(height: 4),
            Text(
              isKor ? '그림을 몇 개 보여 줄까요?' : 'How many pictures to show?',
              style: BoardText.caption,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final count in [2, 3])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => notifier.setQuizOptionCount(count),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: state.quizOptionCount == count
                              ? BoardColors.orange
                              : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: state.quizOptionCount == count
                                ? BoardColors.orange
                                : BoardColors.line,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          isKor ? '$count장' : '$count',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            color: state.quizOptionCount == count
                                ? Colors.white
                                : BoardColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              isKor ? '바꾼 설정이 지금 문제부터 바로 적용돼요' : 'Applies right away',
              style:
                  const TextStyle(fontSize: 11.5, color: BoardColors.inkFaint),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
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
          ],
        ),
      ),
    );
  }
}

class _QuizLoading extends StatelessWidget {
  final bool isKor;

  const _QuizLoading({required this.isKor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: BoardColors.orange,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isKor ? '그림을 준비하고 있어요' : 'Getting pictures ready',
            style: BoardText.caption,
          ),
        ],
      ),
    );
  }
}

class _QuizError extends StatelessWidget {
  final bool isKor;

  const _QuizError({required this.isKor});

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
              isKor ? '그림을 불러오지 못했어요' : "Couldn't load pictures",
              style: BoardText.title,
            ),
            const SizedBox(height: 4),
            Text(
              isKor ? '인터넷 연결을 확인해 주세요' : 'Check the connection',
              style: BoardText.caption,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => context.pop(),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: BoardColors.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isKor ? '돌아가기' : 'Back',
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
