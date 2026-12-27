import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/l10n/app_strings.dart';
import 'package:sakina/core/theme/app_colors.dart';
import 'package:sakina/core/theme/app_theme.dart';
import 'package:sakina/features/splash/splash_screen.dart';

void main() {
  testWidgets(
      'SplashScreen renders custom logo, bilingual Sakina title, tagline, and no CTA button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildLightTheme(isArabic: true),
        darkTheme: AppTheme.buildDarkTheme(isArabic: true),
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

  test('AppTheme.buildDarkTheme matches Quran night reading palette', () {
    final dark = AppTheme.buildDarkTheme(isArabic: true);
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, AppColors.nightBg);
    expect(dark.colorScheme.surface, AppColors.nightCard);
    expect(dark.colorScheme.primary, AppColors.goldLight);
  });
}
