import 'package:material_ui/material_ui.dart';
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
  });

  testWidgets('홈에 성장 단계 3대 메뉴와 핵심 카테고리가 보인다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('초점 카드'), findsOneWidget);
    expect(find.text('사물 카드'), findsOneWidget);
    expect(find.text('그림 찾기'), findsOneWidget);
    expect(find.text('동물'), findsWidgets);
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

  testWidgets('앱이 스플래시에서 시작한다', (tester) async {
    setSurface(tester);
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('FlashKids'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
  });
}
