import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/update_service.dart';
import 'settings_provider.dart';

class UpdateProvider extends ChangeNotifier {
  final UpdateService _service;
  final SettingsProvider _settings;

  String _currentVersionName = '2.5.0';
  int _currentBuildNumber = 21;
  AppReleaseInfo? _latestRelease;
  bool _isChecking = false;
  bool _isDownloading = false;
  int _downloadProgress = 0;
  String? _statusMessage;
  bool _dismissedBanner = false;
  StreamSubscription<int>? _progressSub;

  UpdateProvider({
    required this._service,
    required this._settings,
  }) {
    unawaited(_init());
  }

  String get currentVersionName => _currentVersionName;
  int get currentBuildNumber => _currentBuildNumber;
  AppReleaseInfo? get latestRelease => _latestRelease;
  bool get isChecking => _isChecking;
  bool get isDownloading => _isDownloading;
  int get downloadProgress => _downloadProgress;
  String? get statusMessage => _statusMessage;
  bool get hasUpdate =>
      !kIsWeb &&
      _latestRelease != null &&
      _latestRelease!.isNewerThan(
        currentBuildNumber: _currentBuildNumber,
        currentVersionName: _currentVersionName,
      );
  bool get showBanner => hasUpdate && !_dismissedBanner;

  void dismissBanner() {
    _dismissedBanner = true;
    notifyListeners();
  }

  Future<void> _init() async {
    if (kIsWeb) {
      _statusMessage = _settings.isArabic
          ? 'نسخة الآيفون/الويب تتحدّث تلقائياً مع كل إصدار جديد'
          : 'iPhone/Web app updates automatically with every new release';
      notifyListeners();
      return;
    }
    final cur = await _service.currentVersion();
    _currentVersionName = cur.versionName;
    _currentBuildNumber = cur.buildNumber;
    notifyListeners();
    // Silent non-blocking update check on app launch
    await checkForUpdates(silent: true);
  }

  Future<bool> checkForUpdates({bool silent = false}) async {
    if (kIsWeb) {
      _statusMessage = _settings.isArabic
          ? 'نسخة الآيفون/الويب محدّثة تلقائياً إلى آخر إصدار'
          : 'iPhone/Web app is automatically on the latest version';
      notifyListeners();
      return false;
    }
    if (_isChecking) return hasUpdate;
    _isChecking = true;
    if (!silent) _statusMessage = null;
    notifyListeners();

    final cur = await _service.currentVersion();
    _currentVersionName = cur.versionName;
    _currentBuildNumber = cur.buildNumber;

    final remote = await _service.fetchLatestRelease();
    _latestRelease = remote;
    _isChecking = false;

    final isAr = _settings.isArabic;
    if (remote == null) {
      if (!silent) {
        _statusMessage = isAr
            ? 'تعذّر التحقق من التحديثات — تحقق من الاتصال بالإنترنت'
            : 'Could not check for updates — please check internet';
      }
    } else if (remote.isNewerThan(
      currentBuildNumber: _currentBuildNumber,
      currentVersionName: _currentVersionName,
    )) {
      _dismissedBanner = false;
      _statusMessage = isAr
          ? 'يتوفر تحديث جديد (${remote.versionName})!'
          : 'New update available (${remote.versionName})!';
    } else if (!silent) {
      _statusMessage = isAr
          ? 'التطبيق محدّث إلى آخر إصدار ($_currentVersionName)'
          : 'You are on the latest version ($_currentVersionName)';
    }

    notifyListeners();
    return hasUpdate;
  }

  Future<void> startUpdate() async {
    final release = _latestRelease;
    if (release == null || _isDownloading) return;
    final isAr = _settings.isArabic;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      _statusMessage = isAr
          ? 'لتحديث نسخة الآيفون: حمّل Sakina-iOS.ipa من الموقع وحدّثه عبر iloader أو SideStore (دون حذف بياناتك)'
          : 'To update on iPhone: download Sakina-iOS.ipa and install via iloader or SideStore (keeps all your data)';
      notifyListeners();
      return;
    }

    final allowed = await _service.canRequestPackageInstalls();
    if (!allowed) {
      _statusMessage = isAr
          ? 'فعّل خيار «السماح بتثبيت التطبيقات» ثم اضغط تحديث مجدداً'
          : 'Enable "Install unknown apps" permission, then tap Update again';
      notifyListeners();
      await _service.openInstallPermissionSettings();
      return;
    }

    final abi = await _service.getSupportedAbi();
    final url = release.urlForAbi(abi);
    if (url.isEmpty) return;

    _isDownloading = true;
    _downloadProgress = 0;
    _statusMessage = isAr ? 'جارٍ تنزيل التحديث…' : 'Downloading update…';
    notifyListeners();

    _progressSub?.cancel();
    _progressSub = _service.progressStream.listen(
      (pct) {
        _downloadProgress = pct;
        notifyListeners();
      },
      onError: (_) {},
    );

    try {
      await _service.downloadAndInstall(url);
      _statusMessage = isAr
          ? 'تم التنزيل — اضغط «تحديث» في نافذة النظام لإتمام التثبيت'
          : 'Downloaded — confirm installation in the system prompt';
    } catch (_) {
      _statusMessage = isAr
          ? 'تعذّر تنزيل التحديث — حاول مجدداً'
          : 'Update download failed — please retry';
    } finally {
      _isDownloading = false;
      _progressSub?.cancel();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}
