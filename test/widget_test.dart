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
import 'package:flash_kids/screens/quiz_screen.dart';
import 'package:flash_kids/services/quiz_builder.dart';
import 'package:flash_kids/theme/board_theme.dart';
import 'package:flash_kids/widgets/board_widgets.dart';
import 'package:flash_kids/widgets/photo_image.dart';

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
}
