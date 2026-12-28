class HomeWidgetBridge {
  HomeWidgetBridge._();

  static Future<bool?> saveWidgetData<T>(String id, T? data) async => false;

  static Future<T?> getWidgetData<T>(String id) async => null;

  static Future<bool?> updateWidget({
    String? androidName,
    String? qualifiedAndroidName,
    String? iOSName,
  }) async =>
      false;

  static Future<Uri?> initiallyLaunchedFromHomeWidget() async => null;

  static Stream<Uri?> get widgetClicked => const Stream.empty();
}
