import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/models/quran_models.dart';

/// Mobile implementation storing downloaded MP3 Surahs in the app documents directory.
class QuranDownloadService {
  bool get isSupported => true;

  Future<Directory> _dirForQari(String qariId) async {
    final base = await getApplicationDocumentsDirectory();
    final safeId = qariId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final dir = Directory('${base.path}/sakina_quran_audio/$safeId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _fileFor(String qariId, int surahNumber) async {
    final dir = await _dirForQari(qariId);
    final padded = surahNumber.toString().padLeft(3, '0');
    return File('${dir.path}/$padded.mp3');
  }

  Future<String?> localPathFor(String qariId, int surahNumber) async {
    final f = await _fileFor(qariId, surahNumber);
    if (await f.exists() && await f.length() > 1024) {
      return f.path;
    }
    return null;
  }

  Future<bool> isDownloaded(String qariId, int surahNumber) async =>
      (await localPathFor(qariId, surahNumber)) != null;

  Future<Set<int>> listDownloadedForQari(String qariId) async {
    try {
      final dir = await _dirForQari(qariId);
      final out = <int>{};
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!name.endsWith('.mp3')) continue;
        final numPart = name.replaceAll('.mp3', '');
        final surah = int.tryParse(numPart);
        if (surah != null && surah >= 1 && surah <= 114 && await entity.length() > 1024) {
          out.add(surah);
        }
      }
      return out;
    } catch (_) {
      return <int>{};
    }
  }

  Future<String?> downloadSurah(
    QariVoice qari,
    int surahNumber, {
    void Function(double progress)? onProgress,
  }) async {
    final target = await _fileFor(qari.id, surahNumber);
    final tmp = File('${target.path}.part');
    final client = http.Client();
    IOSink? sink;
    try {
      final req = http.Request('GET', Uri.parse(qari.surahAudioUrlFor(surahNumber)));
      final streamed = await client.send(req).timeout(const Duration(seconds: 30));
      if (streamed.statusCode != 200) return null;

      final total = streamed.contentLength ?? 0;
      var received = 0;
      sink = tmp.openWrite();
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;

      if (await target.exists()) {
        await target.delete();
      }
      await tmp.rename(target.path);
      onProgress?.call(1.0);
      return target.path;
    } catch (_) {
      try {
        await sink?.close();
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      return null;
    } finally {
      client.close();
    }
  }

  Future<void> deleteSurah(String qariId, int surahNumber) async {
    try {
      final f = await _fileFor(qariId, surahNumber);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  Future<int> totalBytesForQari(String qariId) async {
    try {
      final dir = await _dirForQari(qariId);
      var bytes = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          bytes += await entity.length();
        }
      }
      return bytes;
    } catch (_) {
      return 0;
    }
  }
}
