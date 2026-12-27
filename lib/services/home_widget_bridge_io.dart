import 'package:home_widget/home_widget.dart';

class HomeWidgetBridge {
  HomeWidgetBridge._();

  static Future<bool?> saveWidgetData<T>(String id, T? data) =>
      HomeWidget.saveWidgetData<T>(id, data);

  static Future<T?> getWidgetData<T>(String id) =>
      HomeWidget.getWidgetData<T>(id);

  static Future<bool?> updateWidget({
    String? androidName,
    String? qualifiedAndroidName,
  }) =>
      HomeWidget.updateWidget(
        androidName: androidName,
        qualifiedAndroidName: qualifiedAndroidName,
      );

  static Future<Uri?> initiallyLaunchedFromHomeWidget() =>
      HomeWidget.initiallyLaunchedFromHomeWidget();

  static Stream<Uri?> get widgetClicked => HomeWidget.widgetClicked;
}
