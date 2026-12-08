import 'dart:math';

import '../models/flashcard_model.dart';

/// 받침 유무에 맞춰 조사를 붙인다. 예) 사자 + 은/는 → 사자는
String attachJosa(String word, String pair) {
  if (word.isEmpty) return word;
  final code = word.codeUnitAt(word.length - 1);
  if (code < 0xAC00 || code > 0xD7A3) return word + pair[0];
  final hasBatchim = (code - 0xAC00) % 28 != 0;
  return word + (hasBatchim ? pair[0] : pair[1]);
}

/// 그림 찾기 한 문제.
class QuizQuestion {
  final FlashcardItem answer;
  final List<FlashcardItem> options;

  QuizQuestion({required this.answer, required this.options});
}

/// 그림 찾기 TTS 문장. 예) "사자는 어디 있을까?" / "Where is the lion?"
String quizPrompt(FlashcardItem item, String language) {
  if (language == 'kor') {
    return '${attachJosa(item.korWord, '은는')} 어디 있을까?';
  }
  final word = item.engWord.toLowerCase();
  return 'Where is the $word?';
}

/// 같은 카테고리 그림을 우선 오답으로 섞어 문제를 만든다.
List<QuizQuestion> buildQuiz({
  required List<FlashcardCategory> categories,
  required int optionCount,
  int questionCount = 10,
  Random? random,
}) {
  final rng = random ?? Random();
  final pool = <FlashcardItem>[
    for (final c in categories) ...c.items.where((i) => i.image.isNotEmpty),
  ];
  if (pool.length < 2) return const [];

  final shuffled = [...pool]..shuffle(rng);
  final questions = <QuizQuestion>[];
  for (final answer in shuffled) {
    if (questions.length >= questionCount) break;
    if (questions.any((q) => q.answer.korWord == answer.korWord)) continue;

    final sameCategory = pool
        .where((i) =>
            i.categoryPath == answer.categoryPath &&
            i.korWord != answer.korWord)
        .toList()
      ..shuffle(rng);
    final others = pool
        .where((i) =>
            i.categoryPath != answer.categoryPath &&
            i.korWord != answer.korWord)
        .toList()
      ..shuffle(rng);

    final distractors = <FlashcardItem>[];
    for (final candidate in [...sameCategory, ...others]) {
      if (distractors.length >= optionCount - 1) break;
      if (distractors.any((d) => d.korWord == candidate.korWord)) continue;
      distractors.add(candidate);
    }

    final options = [answer, ...distractors]..shuffle(rng);
    questions.add(QuizQuestion(answer: answer, options: options));
  }
  return questions;
}
