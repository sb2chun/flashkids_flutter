import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'screens/about_screen.dart';
import 'screens/card_detail_screen.dart';
import 'screens/flashcard_screen.dart';
import 'screens/focus_card_screen.dart';
import 'screens/home_screen.dart';
import 'screens/parent_screen.dart';
import 'screens/peekaboo_screen.dart';
import 'screens/pop_play_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/soothing_sound_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/board_theme.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/focus', builder: (_, __) => const FocusCardScreen()),
    GoRoute(path: '/flashcards', builder: (_, __) => const FlashcardScreen()),
    GoRoute(path: '/quiz', builder: (_, __) => const QuizScreen()),
    GoRoute(path: '/peekaboo', builder: (_, __) => const PeekabooScreen()),
    GoRoute(path: '/pop', builder: (_, __) => const PopPlayScreen()),
    GoRoute(path: '/soothing', builder: (_, __) => const SoothingSoundScreen()),
    GoRoute(path: '/parent', builder: (_, __) => const ParentScreen()),
    GoRoute(path: '/detail', builder: (_, __) => const CardDetailScreen()),
    GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
  ],
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: BoardColors.paper,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FlashKids',
      debugShowCheckedModeBanner: false,
      theme: BoardTheme.theme,
      routerConfig: _router,
      builder: (context, child) {
        return SafeArea(
          top: false,
          bottom: true,
          child: child!,
        );
      },
    );
  }
}
