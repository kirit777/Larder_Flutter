import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class LarderImageCache {
  static const String _cacheKey = 'larderRecipeImageCache';

  static final CacheManager instance = CacheManager(
    Config(
      _cacheKey,
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 400,
    ),
  );

  /// Expands Flutter's in-memory decoded image cache so revisited screens
  /// render images instantaneously without re-decoding from disk.
  static void configureMemoryCache() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = 300;
    cache.maximumSizeBytes = 150 << 20; // 150 MB
  }

  /// Silently downloads recipe photos into the persistent disk cache in small batches.
  static Future<void> prewarmUrls(Iterable<String> urls) async {
    final valid = urls
        .map((u) => u.trim())
        .where((u) => u.startsWith('http'))
        .toSet()
        .take(18)
        .toList();

    for (final url in valid) {
      try {
        final existing = await instance.getFileFromCache(url);
        if (existing == null) {
          await instance.downloadFile(url);
        }
      } catch (_) {}
    }
  }
}
