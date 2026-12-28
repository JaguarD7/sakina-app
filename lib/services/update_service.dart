import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class AppReleaseInfo {
  final int versionCode;
  final int buildNumber;
  final String versionName;
  final String changelogAr;
  final String changelogEn;
  final String apkArm64Url;
  final String apkArmv7Url;

  const AppReleaseInfo({
    required this.versionCode,
    required this.buildNumber,
    required this.versionName,
    required this.changelogAr,
    required this.changelogEn,
    required this.apkArm64Url,
    required this.apkArmv7Url,
  });

  String urlForAbi(String abi) =>
      abi == 'arm64-v8a' ? apkArm64Url : apkArmv7Url;

  /// Returns true when this remote release is newer than the installed app,
  /// normalizing Android `--split-per-abi` versionCode offsets (1000+n / 2000+n).
  bool isNewerThan({
    required int currentBuildNumber,
    required String currentVersionName,
  }) {
    final localBuild = UpdateService.normalizeBuildNumber(currentBuildNumber);
    final remoteBuild = UpdateService.normalizeBuildNumber(
      buildNumber > 0 ? buildNumber : versionCode,
    );
    if (remoteBuild > localBuild) return true;
    return UpdateService.compareSemanticVersions(
          versionName,
          currentVersionName,
        ) >
        0;
  }

  factory AppReleaseInfo.fromJson(Map<String, dynamic> json) {
    final rawCode = (json['versionCode'] as num?)?.toInt() ?? 0;
    final rawBuild = (json['buildNumber'] as num?)?.toInt();
    return AppReleaseInfo(
      versionCode: rawCode,
      buildNumber: rawBuild ?? UpdateService.normalizeBuildNumber(rawCode),
      versionName: json['versionName'] as String? ?? '1.0.0',
      changelogAr: json['changelogAr'] as String? ?? '',
      changelogEn: json['changelogEn'] as String? ?? '',
      apkArm64Url: json['apkArm64Url'] as String? ?? '',
      apkArmv7Url: json['apkArmv7Url'] as String? ?? '',
    );
  }
}

class UpdateService {
  static const String manifestUrl =
      'https://sakina-islamic-app-h-779a.vercel.app/version.json';

  static const MethodChannel _methodChannel =
      MethodChannel('com.sakina.app.sakina/updater');
  static const EventChannel _progressChannel =
      EventChannel('com.sakina.app.sakina/updater_progress');

  /// Strips Flutter `--split-per-abi` prefixes (`1000+n` for armv7, `2000+n` for arm64).
  static int normalizeBuildNumber(int rawCode) =>
      rawCode >= 1000 ? rawCode % 1000 : rawCode;

  /// Compares dot-separated integer semantic versions (`a > b` -> `> 0`, `a == b` -> `0`).
  static int compareSemanticVersions(String a, String b) {
    List<int> parse(String v) => v
        .split('+')
        .first
        .trim()
        .split('.')
        .map((p) => int.tryParse(p.trim()) ?? 0)
        .toList();

    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Stream<int> get progressStream =>
      _progressChannel.receiveBroadcastStream().map((e) => (e as num).toInt());

  Future<({String versionName, int buildNumber})> currentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final bn = int.tryParse(info.buildNumber) ?? 1;
      return (versionName: info.version, buildNumber: bn);
    } catch (_) {
      return (versionName: '2.3.0', buildNumber: 19);
    }
  }

  Future<AppReleaseInfo?> fetchLatestRelease() async {
    try {
      final uri = Uri.parse(
        '$manifestUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      return AppReleaseInfo.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<String> getSupportedAbi() async {
    if (kIsWeb) return 'arm64-v8a';
    try {
      return await _methodChannel.invokeMethod<String>('getSupportedAbi') ??
          'arm64-v8a';
    } catch (_) {
      return 'arm64-v8a';
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    if (kIsWeb) return false;
    try {
      return await _methodChannel
              .invokeMethod<bool>('canRequestPackageInstalls') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    if (kIsWeb) return;
    try {
      await _methodChannel.invokeMethod<void>('openInstallPermissionSettings');
    } catch (_) {}
  }

  Future<bool> downloadAndInstall(String url) async {
    if (kIsWeb) return false;
    final ok = await _methodChannel.invokeMethod<bool>(
      'downloadAndInstall',
      {'url': url},
    );
    return ok ?? false;
  }
}
