import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../state/app_state.dart';

/// 简单网络图片：用 http 拉取字节并在内存缓存，避免引入 cached_network_image/sqflite（Windows 支持风险）。
class FeibaNetworkImage extends StatefulWidget {
  const FeibaNetworkImage({super.key, required this.url, this.width, this.height, this.fit = BoxFit.cover, this.fallback});

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  static final Map<String, Future<Uint8List?>> _cache = <String, Future<Uint8List?>>{};

  static Future<int> cacheSizeBytes() async {
    final results = await Future.wait(_cache.values);
    var total = 0;
    for (final bytes in results) {
      total += bytes?.length ?? 0;
    }
    return total;
  }

  static void clearImageCache() => _cache.clear();

  static Future<Uint8List?> _load(String url) {
    if (_cache.length > 300) _cache.clear();
    return _cache.putIfAbsent(url, () async {
      try {
        final response = await http.get(Uri.parse(url), headers: const <String, String>{'User-Agent': 'Feiba/1.0'}).timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) return response.bodyBytes;
      } catch (_) {
        return null;
      }
      return null;
    });
  }

  @override
  State<FeibaNetworkImage> createState() => _FeibaNetworkImageState();
}

class _FeibaNetworkImageState extends State<FeibaNetworkImage> {
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = FeibaNetworkImage._load(widget.url);
  }

  @override
  void didUpdateWidget(FeibaNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _future = FeibaNetworkImage._load(widget.url);
  }

  @override
  Widget build(BuildContext context) {
    int loadType = 0;
    try {
      loadType = FeibaScope.of(context).imageLoadType;
    } catch (_) {
      loadType = 0;
    }
    if (loadType == 3) {
      if (widget.fallback != null) return widget.fallback!;
      return Container(
        width: widget.width,
        height: widget.height,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.image_outlined, size: 20),
      );
    }
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(bytes, width: widget.width, height: widget.height, fit: widget.fit);
        }
        if (widget.fallback != null) return widget.fallback!;
        return Container(
          width: widget.width,
          height: widget.height,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.image_outlined, size: 20),
        );
      },
    );
  }
}
