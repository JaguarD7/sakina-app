import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/l10n/app_strings.dart';
import 'package:sakina/core/theme/app_theme.dart';
import 'package:sakina/features/splash/splash_screen.dart';

void main() {
  testWidgets(
      'SplashScreen renders custom logo, bilingual Sakina title, tagline, and no CTA button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildLightTheme(isArabic: true),
        locale: const Locale('ar'),
        home: const SplashScreen(totalDuration: Duration(seconds: 60)),
      ),
    );

    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(Image), findsOneWidget);
    expect(find.text(AppStrings.appNameAr), findsOneWidget);
    expect(find.text('SAKINA'), findsOneWidget);
    expect(find.text(AppStrings.taglineAr), findsOneWidget);
    expect(find.text('ابدأ رحلتك الإيمانية'), findsNothing);
    expect(find.text('Begin Your Spiritual Journey'), findsNothing);
  });
}
