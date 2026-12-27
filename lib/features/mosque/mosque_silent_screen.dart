import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../core/widgets/arabesque_painter.dart';
import '../../data/models/mosque_models.dart';
import '../../providers/mosque_provider.dart';
import '../../providers/settings_provider.dart';

class MosqueSilentScreen extends StatefulWidget {
  const MosqueSilentScreen({super.key});

  @override
  State<MosqueSilentScreen> createState() => _MosqueSilentScreenState();
}

class _MosqueSilentScreenState extends State<MosqueSilentScreen> {
  static const List<int> _radiusPresets = [30, 45, 65, 90];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MosqueProvider>().refreshStatus();
    });
  }

  String _formatDistance(double? meters, bool isAr) {
    if (meters == null) return isAr ? 'غير محدّد' : 'Unknown';
    if (meters < 1000) {
      final rounded = meters.round();
      return isAr ? '${ArabicUtils.formatInt(rounded)} م' : '$rounded m';
    }
    final km = (meters / 1000.0).toStringAsFixed(1);
    return isAr ? '$km كم' : '$km km';
  }

  String _errorMessage(String? code, bool isAr) {
    switch (code) {
      case 'gps_disabled':
        return isAr
            ? 'يرجى تفعيل خدمة الموقع (GPS) أولاً.'
            : 'Please enable GPS location services first.';
      case 'location_denied':
        return isAr
            ? 'تم رفض إذن الموقع — فعّله من إعدادات التطبيق.'
            : 'Location permission denied — enable it in app settings.';
      case 'no_mosques_found':
        return isAr
            ? 'لم يتم العثور على مساجد ضمن ٢ كم — يمكنك حفظ مسجدك يدوياً.'
            : 'No mosques found within 2 km — you can save yours manually.';
      default:
        return isAr
            ? 'تعذّر تحديث بيانات المساجد حالياً — حاول مرة أخرى.'
            : 'Could not refresh nearby mosques right now — please try again.';
    }
  }

  Future<void> _showAddCustomDialog(
    BuildContext context,
    MosqueProvider mosque,
    bool isAr,
    bool isDark,
  ) async {
    final controller = TextEditingController();
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.nightCardElevated : AppColors.warmOffWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isAr ? 'حفظ موقعي الحالي كمسجد' : 'Save Current Location as Mosque',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: titleColor,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'أدخل اسم المسجد ليتم تفعيل الوضع الصامت تلقائياً عند دخولك محيطه.'
                  : 'Enter the mosque name to silence your phone automatically when entering its radius.',
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? AppColors.nightMuted : AppColors.mutedOlive,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: isAr ? 'مثال: جامع الحي' : 'e.g. Neighborhood Mosque',
                filled: true,
                fillColor: isDark ? AppColors.nightSurface : AppColors.softCardTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.goldHairline),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  isDark ? AppColors.goldLight : AppColors.deepForestOlive,
              foregroundColor:
                  isDark ? AppColors.deepForestOliveDark : AppColors.goldLight,
            ),
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(isAr ? 'حفظ المسجد' : 'Save Mosque'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty || !context.mounted) return;
    final ok = await mosque.addCurrentLocationAsMosque(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isAr
                  ? 'تم حفظ «$result» في قائمة المساجد'
                  : 'Saved "$result" to your mosque list')
              : _errorMessage(mosque.lastError, isAr),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final mosque = context.watch<MosqueProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;

    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final mosques = mosque.allMosques;

    final statusLabel = !mosque.isSupportedPlatform
        ? (isAr ? 'عرض تجريبي (أندرويد فقط)' : 'Preview (Android only)')
        : mosque.isSilencedBySakina
            ? (isAr
                ? 'صامت الآن • ${mosque.activeMosqueName ?? 'داخل المسجد'}'
                : 'Silenced Now • ${mosque.activeMosqueName ?? 'Inside Mosque'}')
            : mosque.enabled
                ? (mosque.isServiceRunning
                    ? (isAr ? 'المراقبة نشطة في الخلفية' : 'Monitoring in background')
                    : (isAr ? 'مفعّل — يرجى استكمال الأذونات' : 'Enabled — complete permissions'))
                : (isAr ? 'متوقف حالياً' : 'Currently Off');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAr ? 'الوضع الصامت في المسجد' : 'Mosque Auto-Silent',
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
          if (!mosque.isSupportedPlatform) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.warningAmber.withValues(alpha: 0.16)
                    : AppColors.pastelSand,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.warningAmber.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.warningAmber,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'ميزة كتم الجوال تلقائياً عند دخول المسجد متاحة على نظام Android فقط لأن أنظمة iOS والمتصفح لا تسمح للتطبيقات بالتحكم في وضع الرنين.'
                          : 'Automatic phone silencing on mosque entry is available on Android only, as iOS and browsers restrict ringer control.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Hero Status Card + Master Toggle
          SakinaCard(
            gradient: AppColors.heroGradient,
            showArabesque: true,
            padding: const EdgeInsets.all(18),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: mosque.isSilencedBySakina
                            ? AppColors.mutedChampagneGold
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        mosque.isSilencedBySakina
                            ? Icons.notifications_off_rounded
                            : Icons.mosque_rounded,
                        color: mosque.isSilencedBySakina
                            ? AppColors.deepForestOliveDark
                            : AppColors.goldLight,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'الوضع الصامت التلقائي' : 'Automatic Mosque Silent',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.warmOffWhite,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: mosque.isSilencedBySakina
                                  ? AppColors.goldLight
                                  : AppColors.whiteMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: mosque.enabled,
                      activeThumbColor: AppColors.goldLight,
                      activeTrackColor:
                          AppColors.mutedChampagneGold.withValues(alpha: 0.45),
                      onChanged: (v) async {
                        HapticFeedback.selectionClick();
                        await mosque.setEnabled(v);
                        if (v && mosques.isEmpty && mounted) {
                          unawaited(mosque.scanNearbyMosques(isArabic: isAr));
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'يتعرّف سكينة على المساجد القريبة من الخرائط تلقائياً، ويكتم الجوال فور دخولك نطاق المسجد ثم يعيد الصوت تلقائياً بعد مغادرتك.'
                      : 'Sakina automatically detects nearby mosques from maps, silences your phone on entry, and restores sound after you leave.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppColors.whiteMuted,
                  ),
                ),
                if (mosque.isSilencedBySakina && mosque.isSupportedPlatform) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mutedChampagneGold,
                        foregroundColor: AppColors.deepForestOliveDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        mosque.restoreSoundNow();
                      },
                      icon: const Icon(Icons.volume_up_rounded, size: 19),
                      label: Text(
                        isAr ? 'إعادة الصوت الآن' : 'Restore Sound Now',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (mosque.isSupportedPlatform) ...[
            const SizedBox(height: 18),
            _SectionTitle(
              title: isAr ? 'الأذونات المطلوبة' : 'Required Permissions',
              color: titleColor,
            ),
            const SizedBox(height: 8),
            SakinaCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _PermissionTile(
                    icon: Icons.do_not_disturb_on_outlined,
                    title: isAr
                        ? 'الوصول إلى عدم الإزعاج'
                        : 'Do Not Disturb Access',
                    subtitle: mosque.hasDndPermission
                        ? (isAr ? 'ممنوح وجاهز' : 'Granted & ready')
                        : (isAr
                            ? 'مطلوب لكتم الصوت وإعادته تلقائياً'
                            : 'Required to silence & restore ringer'),
                    granted: mosque.hasDndPermission,
                    isDark: isDark,
                    onTap: mosque.openDndSettings,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _PermissionTile(
                    icon: Icons.my_location_rounded,
                    title: isAr
                        ? 'الموقع (السماح طوال الوقت)'
                        : 'Location (Allow all the time)',
                    subtitle: mosque.hasBackgroundLocationPermission
                        ? (isAr ? 'ممنوح في الخلفية' : 'Granted in background')
                        : mosque.hasLocationPermission
                            ? (isAr
                                ? 'ممنوح أثناء الاستخدام — يُفضّل «طوال الوقت»'
                                : 'While in use — "All the time" recommended')
                            : (isAr
                                ? 'مطلوب لاكتشاف دخولك للمسجد'
                                : 'Required to detect mosque entry'),
                    granted: mosque.hasBackgroundLocationPermission,
                    isDark: isDark,
                    onTap: mosque.openAppSettings,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Radar visualization
          _SectionTitle(
            title: isAr ? 'رادار المساجد القريبة' : 'Nearby Mosque Radar',
            color: titleColor,
            trailing: TextButton.icon(
              onPressed: mosque.isScanning
                  ? null
                  : () async {
                      HapticFeedback.lightImpact();
                      final ok = await mosque.scanNearbyMosques(isArabic: isAr);
                      if (!context.mounted || ok) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(_errorMessage(mosque.lastError, isAr))),
                      );
                    },
              icon: mosque.isScanning
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.radar_rounded, size: 18),
              label: Text(
                mosque.isScanning
                    ? (isAr ? 'جارٍ المسح...' : 'Scanning...')
                    : (isAr ? 'تحديث الخريطة' : 'Scan Now'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _MosqueRadarPainter(
                      userLat: mosque.userLat,
                      userLng: mosque.userLng,
                      mosques: mosques,
                      radiusMeters: mosque.radiusMeters,
                      isDark: isDark,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  mosques.isEmpty
                      ? (isAr
                          ? 'اضغط «تحديث الخريطة» لاكتشاف المساجد القريبة تلقائياً'
                          : 'Tap "Scan Now" to discover nearby mosques automatically')
                      : (isAr
                          ? 'تم رصد ${ArabicUtils.formatInt(mosques.length)} مسجد • نطاق الكتم: ${ArabicUtils.formatInt(mosque.radiusMeters)} م'
                          : '${mosques.length} mosque(s) tracked • Trigger radius: ${mosque.radiusMeters} m'),
                  style: TextStyle(
                    fontSize: 12,
                    color: mutedColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Controls: Action Mode & Radius
          _SectionTitle(
            title: isAr ? 'إعدادات الكتم والنطاق' : 'Silence Mode & Radius',
            color: titleColor,
          ),
          const SizedBox(height: 8),
          SakinaCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'نوع الوضع عند الدخول' : 'Mode on Entry',
                  style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                Row(
                  children: MosqueSilentAction.values.map((action) {
                    final selected = mosque.actionMode == action;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: action == MosqueSilentAction.silent ? 8 : 0,
                        ),
                        child: ChoiceChip(
                          showCheckmark: false,
                          selected: selected,
                          selectedColor: isDark
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive,
                          backgroundColor: isDark
                              ? AppColors.nightSurface
                              : AppColors.softCardTint,
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(
                              action.label(isArabic: isAr),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? (isDark
                                        ? AppColors.deepForestOliveDark
                                        : AppColors.goldLight)
                                    : textColor,
                              ),
                            ),
                          ),
                          onSelected: (_) => mosque.setSilentAction(action),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Text(
                  mosque.actionMode.description(isArabic: isAr),
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'نطاق التفعيل التلقائي (${ArabicUtils.formatInt(mosque.radiusMeters)} متر)'
                      : 'Trigger Radius (${mosque.radiusMeters} m)',
                  style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _radiusPresets.map((r) {
                    final selected = mosque.radiusMeters == r;
                    return ChoiceChip(
                      label: Text(
                        isAr ? '${ArabicUtils.formatInt(r)} م' : '$r m',
                      ),
                      selected: selected,
                      selectedColor: isDark
                          ? AppColors.goldLight
                          : AppColors.deepForestOlive,
                      backgroundColor: isDark
                          ? AppColors.nightSurface
                          : AppColors.softCardTint,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight)
                            : textColor,
                      ),
                      onSelected: (_) => mosque.setRadius(r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: titleColor,
                          side: const BorderSide(color: AppColors.sandWarmGold),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () =>
                            _showAddCustomDialog(context, mosque, isAr, isDark),
                        icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                        label: Text(
                          isAr ? 'حفظ موقعي كمسجد' : 'Save This Mosque',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (mosque.isSupportedPlatform) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? AppColors.goldLight
                                : AppColors.deepForestOlive,
                            foregroundColor: isDark
                                ? AppColors.deepForestOliveDark
                                : AppColors.goldLight,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            if (!mosque.hasDndPermission) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'امنح إذن «عدم الإزعاج» أولاً لتجربة الكتم'
                                        : 'Grant Do Not Disturb access first to test',
                                  ),
                                ),
                              );
                              return;
                            }
                            await mosque.testToggleSilent(isArabic: isAr);
                          },
                          icon: Icon(
                            mosque.isSilencedBySakina
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            size: 18,
                          ),
                          label: Text(
                            mosque.isSilencedBySakina
                                ? (isAr ? 'إلغاء التجربة' : 'Restore')
                                : (isAr ? 'تجربة الصامت' : 'Test Silent'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Mosque List
          _SectionTitle(
            title: isAr ? 'المساجد المتعرّف عليها' : 'Tracked Mosques',
            color: titleColor,
          ),
          const SizedBox(height: 8),
          if (mosques.isEmpty)
            SakinaCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.mosque_outlined,
                    size: 38,
                    color: mutedColor.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'لا توجد مساجد محفوظة بعد. اضغط «تحديث الخريطة» أو أضف موقعك الحالي.'
                        : 'No mosques tracked yet. Tap "Scan Now" or save your current location.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            SakinaCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: mosques.length,
                separatorBuilder: (_, _) =>
                    const Divider(indent: 16, endIndent: 16),
                itemBuilder: (_, i) {
                  final m = mosques[i];
                  final dist = mosque.distanceTo(m);
                  final inside = dist != null && dist <= mosque.radiusMeters;
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: inside
                            ? AppColors.mutedChampagneGold.withValues(alpha: 0.25)
                            : AppColors.softGoldTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        m.isCustom
                            ? Icons.bookmark_rounded
                            : Icons.mosque_rounded,
                        color: inside
                            ? AppColors.mutedChampagneGold
                            : titleColor,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      m.displayName(isArabic: isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      '${_formatDistance(dist, isAr)}${m.isCustom ? (isAr ? ' • مضاف يدوياً' : ' • Saved manually') : ''}',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                    trailing: m.isCustom
                        ? IconButton(
                            tooltip: isAr ? 'حذف' : 'Remove',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.warningAmber,
                            ),
                            onPressed: () => mosque.removeCustomMosque(m.id),
                          )
                        : (inside
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.successEmerald,
                                size: 20,
                              )
                            : null),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color color;
  final Widget? trailing;

  const _SectionTitle({
    required this.title,
    required this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final bool isDark;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    return ListTile(
      leading: Icon(
        icon,
        color: granted ? AppColors.successEmerald : AppColors.warningAmber,
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: mutedColor),
      ),
      trailing: Icon(
        granted ? Icons.check_circle_rounded : Icons.open_in_new_rounded,
        size: 20,
        color: granted ? AppColors.successEmerald : AppColors.sandWarmGold,
      ),
      onTap: onTap,
    );
  }
}

class _MosqueRadarPainter extends CustomPainter {
  final double? userLat;
  final double? userLng;
  final List<MosquePlace> mosques;
  final int radiusMeters;
  final bool isDark;

  const _MosqueRadarPainter({
    required this.userLat,
    required this.userLng,
    required this.mosques,
    required this.radiusMeters,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.44;
    final ringColor = isDark
        ? AppColors.goldLight.withValues(alpha: 0.22)
        : AppColors.deepForestOlive.withValues(alpha: 0.16);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ringColor;

    // Concentric radar rings
    for (final factor in [0.33, 0.66, 1.0]) {
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    // Crosshairs
    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      ringPaint,
    );

    // Highlighted trigger radius zone
    final triggerFill = Paint()
      ..style = PaintingStyle.fill
      ..color = AppColors.mutedChampagneGold.withValues(alpha: isDark ? 0.16 : 0.14);
    final triggerBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = AppColors.mutedChampagneGold.withValues(alpha: 0.75);
    final triggerR = maxR * 0.30;
    canvas.drawCircle(center, triggerR, triggerFill);
    canvas.drawCircle(center, triggerR, triggerBorder);

    // Nearby mosque pins scaled up to 1500m
    if (userLat != null && userLng != null && mosques.isNotEmpty) {
      const radarRangeMeters = 1500.0;
      final cosLat = math.cos(userLat! * math.pi / 180.0);
      for (final m in mosques.take(18)) {
        final dLat = (m.latitude - userLat!) * 111320.0;
        final dLng = (m.longitude - userLng!) * 111320.0 * cosLat;
        final dist = math.sqrt(dLat * dLat + dLng * dLng);
        final norm = (dist / radarRangeMeters).clamp(0.0, 0.96);
        final angle = math.atan2(-dLat, dLng);
        final pinPos = Offset(
          center.dx + math.cos(angle) * maxR * norm,
          center.dy + math.sin(angle) * maxR * norm,
        );
        final isInside = dist <= radiusMeters;
        final pinPaint = Paint()
          ..color = m.isCustom
              ? AppColors.goldLight
              : (isInside
                  ? AppColors.successEmerald
                  : (isDark ? AppColors.goldLight : AppColors.deepForestOlive));
        canvas.drawCircle(pinPos, isInside ? 6.2 : 4.6, pinPaint);
        canvas.drawCircle(
          pinPos,
          isInside ? 9.5 : 7.0,
          Paint()..color = pinPaint.color.withValues(alpha: 0.25),
        );
      }
    }

    // Center user dot
    canvas.drawCircle(
      center,
      10,
      Paint()..color = AppColors.mutedChampagneGold.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      center,
      5.5,
      Paint()..color = isDark ? AppColors.goldLight : AppColors.deepForestOlive,
    );
    canvas.drawCircle(
      center,
      2.2,
      Paint()..color = AppColors.pureWhite,
    );
  }

  @override
  bool shouldRepaint(covariant _MosqueRadarPainter oldDelegate) {
    return oldDelegate.userLat != userLat ||
        oldDelegate.userLng != userLng ||
        oldDelegate.mosques.length != mosques.length ||
        oldDelegate.radiusMeters != radiusMeters ||
        oldDelegate.isDark != isDark;
  }
}
