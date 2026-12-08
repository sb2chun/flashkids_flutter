import 'package:material_ui/material_ui.dart';

/// FlashKids 2D 보드북 팔레트.
/// 0~2세 영유아용 보드북(두꺼운 종이 그림책) 느낌을 위한 색 모음.
class BoardColors {
  const BoardColors._();

  /// 따뜻한 크림 종이 톤 - 앱 전체 배경
  static const Color paper = Color(0xFFFFFDF7);

  /// 하늘 - 0~6개월 초점 카드, 시원한 블록
  static const Color sky = Color(0xFFD4ECFF);
  static const Color skyDeep = Color(0xFFA9D6F5);

  /// 살구 - 사물 카드 블록
  static const Color apricot = Color(0xFFFFE0C2);
  static const Color apricotDeep = Color(0xFFF5C08A);

  /// 민트 - 그림 찾기 블록
  static const Color mint = Color(0xFFCBEAD6);
  static const Color mintDeep = Color(0xFF9FD3B2);

  /// 포인트 오렌지 - 버튼, 강조
  static const Color orange = Color(0xFFFF7A1A);
  static const Color orangeDeep = Color(0xFFE8600A);

  /// 글자 - 따뜻한 먹색
  static const Color ink = Color(0xFF4A3A2C);
  static const Color inkSoft = Color(0xFF8C7A69);
  static const Color inkFaint = Color(0xFFB9A897);

  /// 선, 구분선
  static const Color line = Color(0xFFF0E6D8);
  static const Color card = Color(0xFFFFFFFF);

  /// 신호색(그림 찾기 정답/오답)
  static const Color red = Color(0xFFE8462F);
  static const Color yellow = Color(0xFFFFC93C);

  /// 보조 파스텔(블록 그림자, 장식)
  static const Color lilac = Color(0xFFE6DFFF);
  static const Color peach = Color(0xFFFFD9D2);
}

class BoardTheme {
  const BoardTheme._();

  static ThemeData get theme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Jua',
      scaffoldBackgroundColor: BoardColors.paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BoardColors.orange,
        surface: BoardColors.paper,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: BoardColors.ink,
        displayColor: BoardColors.ink,
      ),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: BoardColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: BoardColors.ink,
      ),
    );
  }

  /// 카드 표면: 살짝 떠 있는 두꺼운 종이 느낌(그림자는 아주 옅게).
  static BoxDecoration surface({
    Color color = BoardColors.card,
    double radius = 28,
    Color? borderColor,
    bool shadow = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? BoardColors.line,
        width: 2,
      ),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: BoardColors.ink.withValues(alpha: 0.05),
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ]
          : null,
    );
  }
}

/// 단어 카드 위에 얹는 굵은 제목용 텍스트 스타일.
class BoardText {
  const BoardText._();

  static const TextStyle h1 = TextStyle(
    fontSize: 30,
    height: 1.2,
    color: BoardColors.ink,
    letterSpacing: -0.5,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    height: 1.25,
    color: BoardColors.ink,
    letterSpacing: -0.3,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    height: 1.3,
    color: BoardColors.ink,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 1.45,
    color: BoardColors.inkSoft,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.3,
    color: BoardColors.inkSoft,
  );
}
