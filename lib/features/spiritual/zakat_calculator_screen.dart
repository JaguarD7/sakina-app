import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/spiritual_models.dart';
import '../../providers/settings_provider.dart';

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  final _cash = TextEditingController();
  final _gold24 = TextEditingController();
  final _gold21 = TextEditingController();
  final _gold18 = TextEditingController();
  final _silver = TextEditingController();
  final _stocks = TextEditingController();
  final _debts = TextEditingController();
  final _goldPrice = TextEditingController(text: '325');

  double _val(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim()) ?? 0.0;

  @override
  void dispose() {
    for (final c in [
      _cash,
      _gold24,
      _gold21,
      _gold18,
      _silver,
      _stocks,
      _debts,
      _goldPrice,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        style: TextStyle(
          color: isDark ? AppColors.nightText : AppColors.darkCharcoal,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: isDark ? AppColors.nightSurface : AppColors.warmOffWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.goldHairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.goldHairline),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;

    final result = ZakatCalculator.calculate(
      cash: _val(_cash),
      gold24g: _val(_gold24),
      gold21g: _val(_gold21),
      gold18g: _val(_gold18),
      silverG: _val(_silver),
      stocks: _val(_stocks),
      debts: _val(_debts),
      gold24PricePerGram: _val(_goldPrice) > 0 ? _val(_goldPrice) : 325.0,
    );

    final currency = isAr ? 'ر.س' : 'SAR';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'حاسبة الزكاة' : 'Zakat Calculator',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        actions: [
          DarkModeToggleButton(
            isDark: isDark,
            tooltip: isAr ? 'الوضع الليلي' : 'Dark Mode',
            onToggle: settings.toggleDarkMode,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          // Instant Result Hero Card
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(20),
            borderRadius: 22,
            child: Column(
              children: [
                Text(
                  result.isDue
                      ? (isAr ? 'مقدار الزكاة الواجبة (٢.٥٪)' : 'Zakat Due (2.5%)')
                      : (isAr ? 'المال لم يبلغ النصاب بعد' : 'Below Nisab Threshold'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmOffWhite.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${result.zakatDue.toStringAsFixed(2)} $currency',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldLight,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ResCol(
                        label: isAr ? 'الصافي الخاضع' : 'Net Zakatable',
                        value: '${result.netZakatable.toStringAsFixed(0)} $currency',
                      ),
                    ),
                    Expanded(
                      child: _ResCol(
                        label: isAr ? 'النصاب (٨٥ جم ذهب)' : 'Nisab (85g Gold)',
                        value: '${result.nisabValue.toStringAsFixed(0)} $currency',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'النقد والاستثمارات' : 'Cash & Investments',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 10),
                _field(
                  isAr ? 'المبالغ النقدية والحسابات البنكية' : 'Cash & Bank Balances',
                  '0',
                  _cash,
                  isDark,
                ),
                _field(
                  isAr ? 'قيمة الأسهم / التجارة الزكوية' : 'Zakatable Stocks / Trade',
                  '0',
                  _stocks,
                  isDark,
                ),
                _field(
                  isAr ? 'الديون المستحقة عليك (تُخصم)' : 'Immediate Debts (Deducted)',
                  '0',
                  _debts,
                  isDark,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          SakinaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'الذهب والفضة (بالجرام)' : 'Gold & Silver (grams)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 10),
                _field(
                  isAr ? 'سعر جرام الذهب عيار ٢٤ ($currency)' : '24k Gold Price / gram ($currency)',
                  '325',
                  _goldPrice,
                  isDark,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        isAr ? 'ذهب عيار ٢٤ (جم)' : '24k (g)',
                        '0',
                        _gold24,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(
                        isAr ? 'ذهب عيار ٢١ (جم)' : '21k (g)',
                        '0',
                        _gold21,
                        isDark,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        isAr ? 'ذهب عيار ١٨ (جم)' : '18k (g)',
                        '0',
                        _gold18,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(
                        isAr ? 'فضة (جم)' : 'Silver (g)',
                        '0',
                        _silver,
                        isDark,
                      ),
                    ),
                  ],
                ),
                if (result.pureGoldGrams > 0)
                  Text(
                    isAr
                        ? 'المعادل الصافي للذهب عيار ٢٤: ${result.pureGoldGrams.toStringAsFixed(1)} جرام'
                        : 'Pure 24k equivalent: ${result.pureGoldGrams.toStringAsFixed(1)} g',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sandWarmGold,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          Text(
            isAr
                ? 'ملاحظة: هذه الحاسبة تقديرية لتسهيل الحساب بعد تمام الحول الهجري، ويُرجى مراجعة أهل العلم في الحالات الخاصة.'
                : 'Note: This is a helpful estimate for wealth held for one lunar year (Hawl). Consult a scholar for special cases.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResCol extends StatelessWidget {
  final String label;
  final String value;

  const _ResCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.pureWhite,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.warmOffWhite.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}
