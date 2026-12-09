import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flash_kids/main.dart';
import 'package:flash_kids/models/flashcard_model.dart';
import 'package:flash_kids/providers/flashcard_provider.dart';
import 'package:flash_kids/screens/flashcard_screen.dart';
import 'package:flash_kids/screens/focus_card_screen.dart';
import 'package:flash_kids/screens/home_screen.dart';
import 'package:flash_kids/screens/peekaboo_screen.dart';
import 'package:flash_kids/screens/pop_play_screen.dart';
import 'package:flash_kids/screens/quiz_screen.dart';
import 'package:flash_kids/screens/soothing_sound_screen.dart';
import 'package:flash_kids/services/sound_service.dart';
import 'package:flash_kids/services/quiz_builder.dart';
import 'package:flash_kids/theme/board_theme.dart';
import 'package:flash_kids/widgets/board_widgets.dart';
import 'package:flash_kids/widgets/photo_image.dart';
import 'package:flash_kids/widgets/pop_particles.dart';

List<FlashcardCategory> _fakeCategories() {
  FlashcardItem item(String kor, String eng, String cat) => FlashcardItem(
        korWord: kor,
        engWord: eng,
        image: 'https://example.com/$eng.png',
        categoryPath: cat,
      );

  return [
    FlashcardCategory(
      path: 'Animals',
      korName: '동물',
      engName: 'Animals',
      items: [item('사자', 'lion', 'Animals'), item('호랑이', 'tiger', 'Animals')],
    ),
    FlashcardCategory(
      path: 'Fruits',
      korName: '과일',
      engName: 'Fruits',
      items: [item('사과', 'apple', 'Fruits'), item('바나나', 'banana', 'Fruits')],
    ),
    FlashcardCategory(
      path: 'Vegetables',
      korName: '채소',
      engName: 'Vegetables',
      items: [item('당근', 'carrot', 'Vegetables')],
    ),
  ];
}

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      categoriesProvider.overrideWith((ref) async => _fakeCategories()),
    ],
    child: MaterialApp(home: child),
  );
}

/// 앱이 백그라운드로 가거나 돌아오는 상황을 테스트에서 흥내 낸다.
Future<void> _sendLifecycle(WidgetTester tester, String state) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/lifecycle',
    const StringCodec().encodeMessage(state),
    (_) {},
  );
  await tester.pump();
}

/// 달래기 소리 테스트용 가짜 재생기(실제 오디오 플러그인 없이 호출만 기록).
class _FakeLoopPlayer implements LoopSoundPlayer {
  final List<String> played = [];
  int stopCalls = 0;
  String? _current;

  @override
  String? get currentAsset => _current;

  @override
  Future<void> playLoop(String assetPath) async {
    played.add(assetPath);
    _current = assetPath;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _current = null;
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> dispose() async {}
}

Widget _wrapWithPlayer(Widget child, _FakeLoopPlayer player) {
  return ProviderScope(
    overrides: [
      loopSoundPlayerProvider.overrideWithValue(player),
      categoriesProvider.overrideWith((ref) async => _fakeCategories()),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  /// 큰 폰 화면(430x932)으로 맞춘다.
  void setSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('한글 조사', () {
    test('받침이 있으면 은, 없으면 는', () {
      expect(attachJosa('사자', '은는'), '사자는');
      expect(attachJosa('당근', '은는'), '당근은');
      expect(attachJosa('코끼리', '은는'), '코끼리는');
    });
  });

  group('그림 찾기 문제 만들기', () {
    test('정답이 보기에 포함되고 보기 수가 맞다', () {
      final questions = buildQuiz(
        categories: _fakeCategories(),
        optionCount: 2,
        questionCount: 4,
      );
      expect(questions, isNotEmpty);
      for (final q in questions) {
        expect(q.options.length, 2);
        expect(q.options.any((o) => o.korWord == q.answer.korWord), isTrue);
      }
    });

    test('3장 보기 설정도 반영된다', () {
      final questions = buildQuiz(
        categories: _fakeCategories(),
        optionCount: 3,
        questionCount: 2,
      );
      for (final q in questions) {
        expect(q.options.length, 3);
      }
    });

    test('문제 문장은 조사와 함께 만들어진다', () {
      final item = FlashcardItem(
        korWord: '사자',
        engWord: 'lion',
        image: 'https://example.com/lion.png',
        categoryPath: 'Animals',
      );
      expect(quizPrompt(item, 'kor'), '사자는 어디 있을까?');
      expect(quizPrompt(item, 'eng'), 'Where is the lion?');
    });

    test('보기 수를 바꿔도 문제와 정답은 그대로 둔 채 보기만 바뀐다', () {
      final questions = buildQuiz(
        categories: _fakeCategories(),
        optionCount: 2,
        questionCount: 4,
      );
      final resized = resizeQuizOptions(
        questions: questions,
        categories: _fakeCategories(),
        optionCount: 3,
      );
      expect(resized.length, questions.length);
      for (var i = 0; i < resized.length; i++) {
        expect(resized[i].answer.korWord, questions[i].answer.korWord);
        expect(resized[i].options.length, 3);
        expect(
          resized[i].options.any((o) => o.korWord == resized[i].answer.korWord),
          isTrue,
        );
      }

      final shrunk = resizeQuizOptions(
        questions: resized,
        categories: _fakeCategories(),
        optionCount: 2,
      );
      for (final q in shrunk) {
        expect(q.options.length, 2);
      }
    });
  });

  testWidgets('홈에 성장 단계 3대 메뉴가 보이고 하단 그림 카드 칩은 없다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('초점 카드'), findsOneWidget);
    expect(find.text('사물 카드'), findsOneWidget);
    expect(find.text('그림 찾기'), findsOneWidget);
    // 위 '사물 카드'와 중복되던 하단 그림 카드 칩 줄은 제거되었다.
    expect(find.byType(CategoryChip), findsNothing);
    expect(find.text('FlashKids'), findsWidgets);

    await tester.tap(find.text('ENG'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Focus Cards'), findsOneWidget);
  });

  testWidgets('초점 카드 화면에서 단계를 바꿀 수 있다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FocusCardScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('초점 카드'), findsOneWidget);
    expect(find.text('1 / 8'), findsOneWidget);
    expect(find.text('동심원'), findsOneWidget);

    await tester.tap(find.text('3~6개월'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('3~6개월'), findsOneWidget);
  });

  testWidgets('사물 카드 화면에 카테고리와 단어가 보인다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('동물'), findsWidgets);
    expect(find.text('1 / 2장'), findsOneWidget);
    expect(find.text('사자'), findsOneWidget);
  });

  testWidgets('그림 찾기 화면에 질문 문장이 보인다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const QuizScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('어디 있을까?'), findsOneWidget);
    expect(find.text('다시 듣기'), findsOneWidget);
  });

  testWidgets('부모 설정 시트에서 화면 잠금을 켜면 2초 눌러야 풀린다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': false});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('화면 터치 잠금'), findsOneWidget);
    expect(find.text('전체화면 모드'), findsOneWidget);

    await tester.tap(find.text('화면 터치 잠금'));
    await tester.pumpAndSettle();
    expect(find.text('2초 눌러 해제'), findsOneWidget);

    // 잠금 중에는 카드를 밀어도 넘어가지 않는다.
    await tester.drag(find.text('사자'), const Offset(-220, 0),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2장'), findsOneWidget);

    // 2초 동안 누르고 있어야 풀린다.
    final hold = await tester.startGesture(
      tester.getCenter(find.text('2초 눌러 해제')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 1000));
    await hold.up();
    await tester.pumpAndSettle();
    expect(find.text('2초 눌러 해제'), findsNothing);
  });

  testWidgets('전체화면 모드에서는 상단 바와 카테고리 칩이 숨는다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': false});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CategoryChip), findsWidgets);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('전체화면 모드'));
    await tester.pumpAndSettle();

    expect(find.byType(CategoryChip), findsNothing);
    expect(find.text('1 / 2장'), findsNothing);

    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryChip), findsWidgets);
  });

  testWidgets('그림 찾기 질문은 큰 글자에 단어가 포인트 컬러로 강조된다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const QuizScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    final promptText = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.textSpan != null &&
            w.textSpan!.toPlainText().contains('어디 있을까?'),
      ),
    );
    final spans = (promptText.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans.length, greaterThanOrEqualTo(2));
    expect(spans.every((s) => s.style!.fontSize! >= 28), isTrue);
    expect(spans.any((s) => s.style!.color == BoardColors.orange), isTrue);
  });

  testWidgets('긴 단어 질문도 넘침 없이 두 줄까지 보인다', (tester) async {
    setSurface(tester);
    final longCats = [
      FlashcardCategory(
        path: 'Animals',
        korName: '동물',
        engName: 'Animals',
        items: [
          FlashcardItem(
            korWord: '파라사우롤로푸스',
            engWord: 'parasaurolophus',
            image: 'https://example.com/p.png',
            categoryPath: 'Animals',
          ),
          FlashcardItem(
            korWord: '스테고사우루스',
            engWord: 'stegosaurus',
            image: 'https://example.com/s.png',
            categoryPath: 'Animals',
          ),
        ],
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) async => longCats),
        ],
        child: const MaterialApp(home: QuizScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('어디 있을까?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('카드 위 재생/일시정지 버튼으로 자동 넘김을 멈추고 다시 켠다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': true, 'fk_interval': 3});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // 처음에는 재생 중이라 일시정지 아이콘이 보인다.
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text('1 / 2장'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    // 멈춘 뒤에는 시간이 지나도 카드가 넘어가지 않는다.
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('1 / 2장'), findsOneWidget);

    // 다시 누르면 자동 넘김이 살아난다.
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('2 / 2장'), findsOneWidget);
  });

  testWidgets('카드 위 최대화 버튼으로 전체화면에 들어가고 나온다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': false});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CategoryChip), findsWidgets);

    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryChip), findsNothing);

    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryChip), findsWidgets);
  });

  testWidgets('하단 카테고리 바는 오른쪽에 더 있다는 힌트를 보여 주고 끝까지 밀면 숨긴다',
      (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': false});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    final hint = find.byKey(const ValueKey('category-scroll-hint'));
    expect(hint, findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(hint, findsNothing);
  });

  testWidgets('앱이 뒤로 가면 자동 넘김이 멈췄다가 돌아오면 다시 돈다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_autoplay': true, 'fk_interval': 3});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const FlashcardScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1 / 2장'), findsOneWidget);

    await _sendLifecycle(tester, 'AppLifecycleState.paused');
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('1 / 2장'), findsOneWidget);

    await _sendLifecycle(tester, 'AppLifecycleState.resumed');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('2 / 2장'), findsOneWidget);
  });

  testWidgets('부모 설정에서 보기를 3장으로 바꾸면 지금 문제부터 3장이 된다', (tester) async {
    SharedPreferences.setMockInitialValues({'fk_quiz_options': 2});
    setSurface(tester);
    await tester.pumpWidget(_wrap(const QuizScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PhotoImage), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();

    expect(find.byType(PhotoImage), findsNWidgets(3));
  });

  testWidgets('앱이 스플래시에서 시작한다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('FlashKids'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
  });

  // ------------------------------------------------------------ 신규 3대 기능
  testWidgets('홈 하단에 아기 놀이 & 달래기 3분할 카드가 보인다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('아기 놀이 & 달래기'), findsOneWidget);
    expect(find.text('까꿍 놀이'), findsOneWidget);
    expect(find.text('톡톡 놀이'), findsOneWidget);
    expect(find.text('달래기 소리'), findsOneWidget);
    expect(find.text('0~18개월'), findsOneWidget);
    expect(find.text('톡 누르면 까꿍!'), findsOneWidget);
    expect(find.text('방울·별·꽃 팡팡!'), findsOneWidget);
    expect(find.text('쉬~·빗소리·오르골'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('까꿍 놀이: 화면을 누르면 친구가 나타나고 잠시 뒤 다음 친구가 준비된다',
      (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const PeekabooScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('까꿍 놀이'), findsOneWidget);
    expect(find.text('화면을 톡 눌러 보세요'), findsOneWidget);

    // 닫힌 상태에서는 친구 이름표가 흐리게 숨어 있다.
    double nameOpacity(String name) {
      final opacity = tester.widget<Opacity>(
        find
            .ancestor(of: find.text(name), matching: find.byType(Opacity))
            .first,
      );
      return opacity.opacity;
    }

    expect(nameOpacity('강아지'), 0);

    await tester.tap(find.byKey(const ValueKey('peekaboo-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('강아지'), findsOneWidget);
    expect(nameOpacity('강아지'), greaterThan(0.9));

    // 2.5초 뒤에는 스스로 닫히고 다음 친구가 기다린다.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('peekaboo-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('고양이'), findsOneWidget);
  });

  testWidgets('까꿍 놀이: 영어 모드에서는 영어 이름과 인사가 나온다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const PeekabooScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('ENG'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Peekaboo'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('peekaboo-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Puppy'), findsOneWidget);
  });

  testWidgets('톡톡 놀이: 누르면 여러 모양의 파티클이 터지고 잠시 뒤 스스로 멈춘다',
      (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const PopPlayScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    final stage = find.byKey(const ValueKey('pop-stage'));
    expect(stage, findsOneWidget);

    PopStagePainter painter() =>
        tester.widget<CustomPaint>(stage).painter! as PopStagePainter;

    expect(painter().system.particles, isEmpty);

    await tester.tap(stage);
    await tester.pump(const Duration(milliseconds: 16));
    final particles = painter().system.particles;
    expect(particles.length, greaterThan(6));
    // 한 번 터뜨릴 때 모양이 하나로 고정되지 않고 섞여 나온다.
    expect(particles.map((p) => p.shape).toSet().length, greaterThan(1));

    await tester.pump(const Duration(milliseconds: 300));
    expect(painter().system.particles, isNotEmpty);

    // 수명이 다하면 파티클이 모두 사라져 프레임을 멈춘다.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 2));
    expect(painter().system.particles, isEmpty);
  });

  testWidgets('톡톡 놀이: 테마 칩을 바꾸면 그 모양만 나온다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const PopPlayScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('꽃·하트'));
    await tester.pump(const Duration(milliseconds: 200));

    final stage = find.byKey(const ValueKey('pop-stage'));
    await tester.tap(stage);
    await tester.pump(const Duration(milliseconds: 16));

    final painter = tester.widget<CustomPaint>(stage).painter! as PopStagePainter;
    final shapes = painter.system.particles.map((p) => p.shape).toSet();
    expect(shapes, isNotEmpty);
    expect(
      shapes.every((s) => s == PopShape.petal || s == PopShape.heart),
      isTrue,
    );
  });

  testWidgets('달래기 소리: 카드를 누르면 루프 재생되고 정지 버튼으로 멈춘다', (tester) async {
    final player = _FakeLoopPlayer();
    setSurface(tester);
    await tester.pumpWidget(_wrapWithPlayer(const SoothingSoundScreen(), player));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('달래기 소리'), findsOneWidget);
    expect(find.text('쉬~ 소리'), findsOneWidget);
    expect(find.text('부드러운 빗소리'), findsOneWidget);
    expect(find.text('오르골 자장가'), findsOneWidget);
    expect(find.text('엄마 심장박동'), findsOneWidget);
    expect(player.played, isEmpty);

    await tester.tap(find.text('부드러운 빗소리'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(player.played, ['assets/sounds/rain.wav']);
    expect(find.text('재생 중'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('soothing-stop')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(player.stopCalls, 1);
    expect(find.text('재생 중'), findsNothing);
  });

  testWidgets('달래기 소리: 15분 타이머를 고르면 남은 시간이 줄어들고 0이 되면 멈춘다',
      (tester) async {
    final player = _FakeLoopPlayer();
    setSurface(tester);
    await tester.pumpWidget(_wrapWithPlayer(const SoothingSoundScreen(), player));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('15분'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('쉬~ 소리'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(player.played, ['assets/sounds/shush.wav']);
    expect(find.textContaining('15:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('14:59'), findsOneWidget);

    // 남은 시간이 다 되면 스스로 멈춘다(타이머를 1초 간격으로 당겨 확인).
    await tester.pump(const Duration(minutes: 15));
    await tester.pump(const Duration(seconds: 1));
    expect(player.stopCalls, greaterThanOrEqualTo(1));
    expect(find.text('재생 중'), findsNothing);
  });

  testWidgets('달래기 소리: 수면 모드로 화면을 어둡게 하고 다시 밝힌다', (tester) async {
    final player = _FakeLoopPlayer();
    setSurface(tester);
    await tester.pumpWidget(_wrapWithPlayer(const SoothingSoundScreen(), player));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(Icons.brightness_3_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.brightness_3_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.brightness_5_rounded), findsOneWidget);

    // 어두워진 화면은 아무 곳이나 눌러도 다시 밝아진다.
    await tester.tap(find.text('화면을 누르면 밝아져요'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.brightness_3_rounded), findsOneWidget);
  });
}
