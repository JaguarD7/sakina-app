import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/l10n/app_strings.dart';
import 'package:sakina/core/theme/app_theme.dart';
import 'package:sakina/features/splash/splash_screen.dart';

void main() {
  testWidgets('SplashScreen renders Sakina brand title and Quranic tagline',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildLightTheme(isArabic: true),
        locale: const Locale('ar'),
        home: const SplashScreen(totalDuration: Duration(seconds: 60)),
      ),
    );

    await tester.pump(const Duration(seconds: 5));
    expect(find.text(AppStrings.appNameAr), findsOneWidget);
    expect(find.text(AppStrings.taglineAr), findsOneWidget);
  });
}
