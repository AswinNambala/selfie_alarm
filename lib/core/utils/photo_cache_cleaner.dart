import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Manages temporary selfie capture files strictly inside the app cache folder.
/// Never writes to gallery or external storage.
abstract class PhotoCacheStore {
  Future<Directory> getChallengeCacheDir();
  Future<void> deleteFile(String? path);
  Future<void> clearAll();
}

class AppPhotoCacheStore implements PhotoCacheStore {
  const AppPhotoCacheStore();

  static const String folderName = 'selfie_challenge_tmp';

  @override
  Future<Directory> getChallengeCacheDir() async {
    final cacheRoot = await getTemporaryDirectory();
    final dir = Directory('${cacheRoot.path}${Platform.pathSeparator}$folderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<void> deleteFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup; directory sweep handles leftovers.
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final cacheRoot = await getTemporaryDirectory();
      final dir =
          Directory('${cacheRoot.path}${Platform.pathSeparator}$folderName');
      if (await dir.exists()) {
        await for (final entity in dir.list(followLinks: false)) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {
      // Safe no-op in tests or environments without path_provider binding.
    }
  }
}

final photoCacheStoreProvider = Provider<PhotoCacheStore>((ref) {
  return const AppPhotoCacheStore();
});
