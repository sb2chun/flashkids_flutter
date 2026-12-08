class AppConstants {
  static const String repoOwner = 'sb2chun';
  static const String repoName = 'baby-flashcard';
  static const String githubPagesUrl =
      'https://$repoOwner.github.io/$repoName/flashcards.json';
  static const String cacheKey = 'flashcards_data';
  static const Duration cacheDuration = Duration(hours: 1);

  static const String appVersion = '1.1.0';

  /// 0~2세 생활 인지에 맞는 8개 핵심 카테고리(JSON의 path 기준, 노출 순서 유지).
  static const List<String> coreCategoryPaths = [
    'Animals',
    'Fruits',
    'Vegetables',
    'Transportations',
    'Dinosaur',
    'Flowers',
    'Colors',
    'Weather',
  ];

  /// 네트워크 없이도 이름을 보여 줄 수 있는 기본 이름표.
  static const Map<String, List<String>> coreCategoryNames = {
    'Animals': ['동물', 'Animals'],
    'Fruits': ['과일', 'Fruits'],
    'Vegetables': ['채소', 'Vegetables'],
    'Transportations': ['교통수단', 'Transport'],
    'Dinosaur': ['공룡', 'Dinosaur'],
    'Flowers': ['꽃', 'Flowers'],
    'Colors': ['색깔', 'Colors'],
    'Weather': ['날씨', 'Weather'],
  };

  /// 영어 모드에서 칩에 들어갈 짧은 이름.
  static const Map<String, String> englishShortNames = {
    'Transportations': 'Transport',
  };

  /// 카테고리 칩에 쓰는 파스텔 배경(핵심 8개).
  static const Map<String, int> coreCategoryTints = {
    'Animals': 0xFFFFF0DC,
    'Fruits': 0xFFFFE6E0,
    'Vegetables': 0xFFE8F6E3,
    'Transportations': 0xFFE4F0FF,
    'Dinosaur': 0xFFE9F7EF,
    'Flowers': 0xFFFDE7F1,
    'Colors': 0xFFFFF6D6,
    'Weather': 0xFFE3F4F8,
  };
}
