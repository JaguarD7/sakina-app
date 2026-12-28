import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

class HomeWidgetBridge {
  HomeWidgetBridge._();

  static const String iosAppGroupId = 'group.com.sakina.app.sakina';
  static const MethodChannel _iosWidgetChannel =
      MethodChannel('com.sakina.app.sakina/lockscreen_widget');
  static bool _appGroupConfigured = false;

  static Future<void> _ensureIosAppGroup() async {
    if (_appGroupConfigured ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    var resolvedGroupId = iosAppGroupId;
    try {
      final dynamicGroup =
          await _iosWidgetChannel.invokeMethod<String>('getAppGroupId');
      if (dynamicGroup != null && dynamicGroup.trim().isNotEmpty) {
        resolvedGroupId = dynamicGroup.trim();
      }
    } catch (_) {}
    try {
      await HomeWidget.setAppGroupId(resolvedGroupId);
      _appGroupConfigured = true;
    } catch (_) {}
  }

  static Future<bool?> saveWidgetData<T>(String id, T? data) async {
    await _ensureIosAppGroup();
    return HomeWidget.saveWidgetData<T>(id, data);
  }

  static Future<T?> getWidgetData<T>(String id) async {
    await _ensureIosAppGroup();
    return HomeWidget.getWidgetData<T>(id);
  }

  static Future<bool?> updateWidget({
    String? androidName,
    String? qualifiedAndroidName,
    String? iOSName,
  }) async {
    await _ensureIosAppGroup();
    return HomeWidget.updateWidget(
      androidName: androidName,
      qualifiedAndroidName: qualifiedAndroidName,
      iOSName: iOSName,
    );
  }

  static Future<Uri?> initiallyLaunchedFromHomeWidget() async {
    await _ensureIosAppGroup();
    return HomeWidget.initiallyLaunchedFromHomeWidget();
  }

  static Stream<Uri?> get widgetClicked => HomeWidget.widgetClicked;
}
