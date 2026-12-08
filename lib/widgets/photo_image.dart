import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/board_theme.dart';

/// 실사 카드 이미지.
///
/// 원본 저장소에는 확장자가 `.png`인데 실제로는 JPEG인 사진이 많아, 웹 브라우저는
/// MIME 타입 불일치(`X-Content-Type-Options: nosniff`)로 그 사진을 그리지 못한다.
/// 그래서 웹에서는 바이트를 직접 받아 디코딩해 어떤 형식이든 표시하고,
/// 모바일에서는 디스크 캐시가 있는 CachedNetworkImage를 그대로 쓴다.
class PhotoImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const PhotoImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ?? const _PhotoFallback(loading: true);
    if (!kIsWeb) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 220),
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) =>
            errorWidget ?? const _PhotoFallback(loading: false),
      );
    }
    return _WebPhoto(
      url: url,
      fit: fit,
      placeholder: fallback,
      errorWidget: errorWidget ?? const _PhotoFallback(loading: false),
    );
  }
}

class _WebPhoto extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final Widget placeholder;
  final Widget errorWidget;

  const _WebPhoto({
    required this.url,
    required this.fit,
    required this.placeholder,
    required this.errorWidget,
  });

  @override
  State<_WebPhoto> createState() => _WebPhotoState();
}

class _WebPhotoState extends State<_WebPhoto> {
  static final Dio _dio = Dio();
  static final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();
  static const int _cacheLimit = 80;

  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _WebPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final url = widget.url;
    if (url.isEmpty) {
      setState(() => _failed = true);
      return;
    }
    final cached = _cache.remove(url);
    if (cached != null) {
      _cache[url] = cached;
      setState(() => _bytes = cached);
      return;
    }
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 25),
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      final bytes = Uint8List.fromList(data);
      _cache[url] = bytes;
      if (_cache.length > _cacheLimit) {
        _cache.remove(_cache.keys.first);
      }
      if (mounted) setState(() => _bytes = bytes);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.errorWidget;
    final bytes = _bytes;
    if (bytes == null) return widget.placeholder;
    return Image.memory(
      bytes,
      fit: widget.fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => widget.errorWidget,
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  final bool loading;

  const _PhotoFallback({required this.loading});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BoardColors.apricot.withValues(alpha: 0.45),
      child: Center(
        child: Icon(
          loading ? Icons.image_outlined : Icons.image_not_supported_outlined,
          size: 26,
          color: BoardColors.inkFaint,
        ),
      ),
    );
  }
}
