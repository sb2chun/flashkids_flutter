import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/flashcard_model.dart';
import '../services/flashcard_service.dart';
import '../services/tts_service.dart';

final flashcardServiceProvider = Provider((_) => FlashcardService());
final ttsServiceProvider = Provider((_) => TtsService());

final categoriesProvider = FutureProvider<List<FlashcardCategory>>((ref) {
  return ref.read(flashcardServiceProvider).fetchCategories();
});

/// 0~2세 메인에 노출하는 핵심 8개 카테고리(정해진 순서).
final coreCategoriesProvider = Provider<List<FlashcardCategory>>((ref) {
  final all = ref.watch(categoriesProvider).valueOrNull ?? const [];
  return pickCoreCategories(all);
});

/// 전체 카테고리 중 핵심 8개만 골라 순서를 맞춘다.
/// 아직 데이터가 없으면 이름표만 담은 빈 카테고리를 돌려줘 홈이 비지 않게 한다.
List<FlashcardCategory> pickCoreCategories(List<FlashcardCategory> all) {
  final byPath = {for (final c in all) c.path: c};
  return [
    for (final path in AppConstants.coreCategoryPaths)
      byPath[path] ??
          FlashcardCategory(
            path: path,
            korName: AppConstants.coreCategoryNames[path]?[0] ?? path,
            engName: AppConstants.coreCategoryNames[path]?[1] ?? path,
            items: const [],
          ),
  ];
}

class FlashcardState {
  final String language;

  /// 현재 고른 카테고리 path
  final String categoryPath;
  final bool isAutoPlay;
  final int intervalSeconds;
  final bool hideWord;
  final bool isRandom;
  final bool isTtsEnabled;
  final int currentIndex;
  final List<FlashcardItem> items;
  final int quizOptionCount;

  /// 화면 터치 잠금(아기 오터치 방지). 앱을 껐다 켜면 풀린다.
  final bool isScreenLocked;

  /// 전체화면 모드(상단 바·하단 카테고리 칩 숨김). 앱을 껐다 켜면 풀린다.
  final bool isFullScreen;

  const FlashcardState({
    this.language = 'kor',
    this.categoryPath = 'Animals',
    this.isAutoPlay = true,
    this.intervalSeconds = 5,
    this.hideWord = false,
    this.isRandom = false,
    this.isTtsEnabled = true,
    this.currentIndex = 0,
    this.items = const [],
    this.quizOptionCount = 2,
    this.isScreenLocked = false,
    this.isFullScreen = false,
  });

  FlashcardState copyWith({
    String? language,
    String? categoryPath,
    bool? isAutoPlay,
    int? intervalSeconds,
    bool? hideWord,
    bool? isRandom,
    bool? isTtsEnabled,
    int? currentIndex,
    List<FlashcardItem>? items,
    int? quizOptionCount,
    bool? isScreenLocked,
    bool? isFullScreen,
  }) {
    return FlashcardState(
      language: language ?? this.language,
      categoryPath: categoryPath ?? this.categoryPath,
      isAutoPlay: isAutoPlay ?? this.isAutoPlay,
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      hideWord: hideWord ?? this.hideWord,
      isRandom: isRandom ?? this.isRandom,
      isTtsEnabled: isTtsEnabled ?? this.isTtsEnabled,
      currentIndex: currentIndex ?? this.currentIndex,
      items: items ?? this.items,
      quizOptionCount: quizOptionCount ?? this.quizOptionCount,
      isScreenLocked: isScreenLocked ?? this.isScreenLocked,
      isFullScreen: isFullScreen ?? this.isFullScreen,
    );
  }

  bool get isKor => language == 'kor';
}

class FlashcardNotifier extends StateNotifier<FlashcardState> {
  FlashcardNotifier() : super(const FlashcardState());

  static const _prefsLang = 'fk_language';
  static const _prefsAutoPlay = 'fk_autoplay';
  static const _prefsInterval = 'fk_interval';
  static const _prefsHideWord = 'fk_hide_word';
  static const _prefsRandom = 'fk_random';
  static const _prefsTts = 'fk_tts';
  static const _prefsQuizOptions = 'fk_quiz_options';

  bool _settingsLoaded = false;

  /// 부모가 바꾼 설정을 앱 재시작 뒤에도 유지한다.
  Future<void> loadSettings() async {
    if (_settingsLoaded) return;
    _settingsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      state = state.copyWith(
        language: prefs.getString(_prefsLang) ?? state.language,
        isAutoPlay: prefs.getBool(_prefsAutoPlay) ?? state.isAutoPlay,
        intervalSeconds: prefs.getInt(_prefsInterval) ?? state.intervalSeconds,
        hideWord: prefs.getBool(_prefsHideWord) ?? state.hideWord,
        isRandom: prefs.getBool(_prefsRandom) ?? state.isRandom,
        isTtsEnabled: prefs.getBool(_prefsTts) ?? state.isTtsEnabled,
        quizOptionCount:
            prefs.getInt(_prefsQuizOptions) ?? state.quizOptionCount,
      );
    } catch (_) {
      // 저장소를 쓸 수 없는 환경(테스트, 일부 웹 브라우저)에서는 기본값 유지.
    }
  }

  Future<void> _persist(String key, Object value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is String) await prefs.setString(key, value);
      if (value is bool) await prefs.setBool(key, value);
      if (value is int) await prefs.setInt(key, value);
    } catch (_) {
      // 저장 실패는 화면 동작에 영향을 주지 않는다.
    }
  }

  void setLanguage(String lang) {
    state = state.copyWith(language: lang);
    _persist(_prefsLang, lang);
  }

  void toggleLanguage() => setLanguage(state.isKor ? 'eng' : 'kor');

  /// 카테고리 하나를 고른다(핵심 8개 칩).
  void selectCategory(String path, List<FlashcardCategory> allCategories) {
    state = state.copyWith(
      categoryPath: path,
      items: _maybeShuffle(_itemsFor(path, allCategories)),
      currentIndex: 0,
    );
  }

  /// 카드 화면 진입 시 현재 카테고리 카드 목록을 준비한다.
  void ensureItems(List<FlashcardCategory> allCategories) {
    if (state.items.isNotEmpty) return;
    state = state.copyWith(
      items: _maybeShuffle(_itemsFor(state.categoryPath, allCategories)),
      currentIndex: 0,
    );
  }

  void toggleAutoPlay() {
    state = state.copyWith(isAutoPlay: !state.isAutoPlay);
    _persist(_prefsAutoPlay, state.isAutoPlay);
  }

  void setInterval(int sec) {
    state = state.copyWith(intervalSeconds: sec);
    _persist(_prefsInterval, sec);
  }

  void toggleHideWord() {
    state = state.copyWith(hideWord: !state.hideWord);
    _persist(_prefsHideWord, state.hideWord);
  }

  void toggleTts() {
    state = state.copyWith(isTtsEnabled: !state.isTtsEnabled);
    _persist(_prefsTts, state.isTtsEnabled);
  }

  void toggleRandom(List<FlashcardCategory> allCategories) {
    final next = !state.isRandom;
    state = state.copyWith(
      isRandom: next,
      items: _maybeShuffle(
        _itemsFor(state.categoryPath, allCategories),
        force: next,
      ),
      currentIndex: 0,
    );
    _persist(_prefsRandom, next);
  }

  void setQuizOptionCount(int count) {
    state = state.copyWith(quizOptionCount: count);
    _persist(_prefsQuizOptions, count);
  }

  /// 화면 터치 잠금. 아이가 스와이프·뒤로가기·카테고리를 건드려도 바뀌지 않는다.
  /// 앱 재시작 뒤에 잠긴 채로 남지 않도록 저장하지 않는다.
  void setScreenLocked(bool locked) {
    state = state.copyWith(isScreenLocked: locked);
  }

  /// 상단 바와 하단 카테고리 칩을 숨기고 그림에 집중하는 모드.
  void setFullScreen(bool fullScreen) {
    state = state.copyWith(isFullScreen: fullScreen);
  }

  void setIndex(int index) => state = state.copyWith(currentIndex: index);

  void next() {
    if (state.items.isEmpty) return;
    state = state.copyWith(
      currentIndex: (state.currentIndex + 1) % state.items.length,
    );
  }

  void previous() {
    if (state.items.isEmpty) return;
    state = state.copyWith(
      currentIndex:
          (state.currentIndex - 1 + state.items.length) % state.items.length,
    );
  }

  List<FlashcardItem> _itemsFor(
    String path,
    List<FlashcardCategory> allCategories,
  ) {
    for (final c in allCategories) {
      if (c.path == path) return c.items;
    }
    return const [];
  }

  List<FlashcardItem> _maybeShuffle(List<FlashcardItem> items,
      {bool force = false}) {
    if (!state.isRandom && !force) return items;
    final list = [...items];
    list.shuffle(Random());
    return list;
  }
}

final flashcardNotifierProvider =
    StateNotifierProvider<FlashcardNotifier, FlashcardState>(
  (_) => FlashcardNotifier(),
);
