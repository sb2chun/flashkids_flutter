import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:flutter/services.dart'; // MissingPluginException
import 'package:flutter_tts/flutter_tts.dart';

/// 아이 목소리에 가까운 발음 재생. 소리를 낼 수 없는 환경에서도 절대 예외를 던지지 않는다.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _unavailable = false;
  String _currentLanguage = '';

  Future<void> init() async {
    if (_initialized || _unavailable) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.05);
      await _tts.setSpeechRate(kIsWeb ? 0.55 : 0.45);
      _initialized = true;
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> speak(String text, String language) async {
    if (text.isEmpty) return;
    await init();
    if (_unavailable) return;

    final lang = language == 'kor' ? 'ko-KR' : 'en-US';
    try {
      if (_currentLanguage != lang) {
        await _tts.setLanguage(lang);
        _currentLanguage = lang;
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> stop() async {
    if (_unavailable) return;
    try {
      await _tts.stop();
    } catch (e) {
      _handleError(e);
    }
  }

  void _handleError(Object error) {
    // 플러그인이 없는 환경(위젯 테스트, 일부 브라우저)에서는 다시 시도하지 않는다.
    if (error is MissingPluginException) {
      _unavailable = true;
    }
  }
}
