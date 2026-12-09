import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// 아기 달래기용 배경 사운드를 반복 재생하는 재생기.
/// 소리를 낼 수 없는 환경(웹 자동재생 차단, 테스트)에서도 화면이 멈추지 않도록
/// 모든 호출은 예외를 밖으로 던지지 않는다.
abstract class LoopSoundPlayer {
  /// 같은 곡을 다시 요청하면 무시한다.
  Future<void> playLoop(String assetPath);

  Future<void> stop();

  Future<void> setVolume(double volume);

  Future<void> dispose();

  /// 지금 흐르고 있는 곡(없으면 null).
  String? get currentAsset;
}

class JustAudioLoopPlayer implements LoopSoundPlayer {
  final AudioPlayer _player = AudioPlayer();
  bool _broken = false;
  String? _current;
  double _volume = 1.0;

  @override
  String? get currentAsset => _current;

  @override
  Future<void> playLoop(String assetPath) async {
    if (_broken) return;
    try {
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(_volume);
      if (_current != assetPath) {
        if (kIsWeb) {
          // 웹 빌드에서는 `assets/` 키가 `assets/assets/...` 경로로 서빙된다.
          await _player
              .setUrl(Uri.base.resolve('assets/$assetPath').toString());
        } else {
          await _player.setAsset(assetPath);
        }
        _current = assetPath;
      }
      unawaited(_player.seek(Duration.zero));
      unawaited(_player.play());
    } catch (error) {
      _handleError(error);
    }
  }

  @override
  Future<void> stop() async {
    if (_broken) return;
    try {
      await _player.stop();
    } catch (error) {
      _handleError(error);
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    if (_broken) return;
    try {
      await _player.setVolume(_volume);
    } catch (error) {
      _handleError(error);
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (_) {
      // 이미 닫힌 재생기면 무시한다.
    }
  }

  void _handleError(Object error) {
    // 플러그인이 없는 환경(위젯 테스트)이나 브라우저 정책에 막히면 조용히 포기한다.
    _broken = true;
    _current = null;
  }
}

/// 톡톡 놀이의 짧은 효과음. 연타해도 소리가 끊기지 않도록 여러 개를 돌려 쓴다.
abstract class TapSoundPlayer {
  Future<void> tap();
  Future<void> dispose();
}

class JustAudioTapSoundPlayer implements TapSoundPlayer {
  static const List<String> _sounds = [
    'assets/sounds/pop_tok.wav',
    'assets/sounds/pop_bubble.wav',
    'assets/sounds/pop_ding.wav',
    'assets/sounds/pop_sparkle.wav',
  ];

  final List<AudioPlayer> _pool = [];
  bool _broken = false;
  bool _ready = false;
  int _cursor = 0;

  Future<void> _prepare() async {
    if (_ready || _broken) return;
    try {
      for (final sound in _sounds) {
        final player = AudioPlayer();
        if (kIsWeb) {
          await player.setUrl(Uri.base.resolve('assets/$sound').toString());
        } else {
          await player.setAsset(sound);
        }
        _pool.add(player);
      }
      _ready = true;
    } catch (_) {
      _broken = true;
      for (final player in _pool) {
        unawaited(player.dispose());
      }
      _pool.clear();
    }
  }

  @override
  Future<void> tap() async {
    await _prepare();
    if (_broken || _pool.isEmpty) return;
    final player = _pool[_cursor % _pool.length];
    _cursor++;
    try {
      unawaited(player.seek(Duration.zero));
      unawaited(player.play());
    } catch (_) {
      _broken = true;
    }
  }

  @override
  Future<void> dispose() async {
    for (final player in _pool) {
      try {
        await player.dispose();
      } catch (_) {
        // 무시
      }
    }
    _pool.clear();
  }
}

final loopSoundPlayerProvider = Provider<LoopSoundPlayer>((ref) {
  final player = JustAudioLoopPlayer();
  ref.onDispose(player.dispose);
  return player;
});

final tapSoundPlayerProvider = Provider<TapSoundPlayer>((ref) {
  final player = JustAudioTapSoundPlayer();
  ref.onDispose(player.dispose);
  return player;
});
