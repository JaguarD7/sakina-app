import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/arabic_utils.dart';
import '../../data/models/mosque_models.dart';
import '../../providers/settings_provider.dart';

enum _EditorMode { polygon, circle }

enum _MapLayerStyle { satellite, streets, clean }

/// Full-screen interactive map editor allowing users to outline a mosque by
/// tapping **Polygon Corners** (`تحديد الزوايا`) or placing a **Custom Circle**
/// (`تحديد دائرة`) with a real-time meter-scaled radius slider.
class MosqueMapEditorScreen extends StatefulWidget {
  final LatLng initialCenter;
  final LatLng? userLocation;
  final MosquePlace? existingMosque;

  const MosqueMapEditorScreen({
    super.key,
    required this.initialCenter,
    this.userLocation,
    this.existingMosque,
  });

  @override
  State<MosqueMapEditorScreen> createState() => _MosqueMapEditorScreenState();
}

class _MosqueMapEditorScreenState extends State<MosqueMapEditorScreen> {
  static const ColorFilter _darkMapTileFilter = ColorFilter.matrix(<double>[
    -0.78, 0, 0, 0, 221,
    0, -0.75, 0, 0, 225,
    0, 0, -0.78, 0, 226,
    0, 0, 0, 1, 0,
  ]);

  final MapController _mapController = MapController();
  late final TextEditingController _nameController;

  _EditorMode _mode = _EditorMode.polygon;
  _MapLayerStyle _layerStyle = _MapLayerStyle.satellite;

  final List<LatLng> _corners = [];
  late LatLng _circleCenter;
  double _circleRadius = 45.0;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingMosque;
    _nameController = TextEditingController(
      text: existing != null ? existing.nameAr : '',
    );
    _circleCenter = existing != null
        ? LatLng(existing.latitude, existing.longitude)
        : widget.initialCenter;

    if (existing != null) {
      if (existing.hasPolygon) {
        _mode = _EditorMode.polygon;
        _corners.addAll(
          existing.polygon.map((p) => LatLng(p.lat, p.lng)),
        );
      } else {
        _mode = _EditorMode.circle;
        _circleRadius = (existing.customRadiusMeters ?? 45.0).clamp(
          MosqueGeofenceEvaluator.minCustomRadiusMeters.toDouble(),
          MosqueGeofenceEvaluator.maxCustomRadiusMeters.toDouble(),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _moveMap(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {}
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    try {
      final cam = _mapController.camera;
      _mapController.move(cam.center, (cam.zoom + delta).clamp(4.0, 20.0));
    } catch (_) {}
  }

  void _handleMapTap(LatLng point) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_mode == _EditorMode.polygon) {
        _corners.add(point);
      } else {
        _circleCenter = point;
      }
    });
  }

  void _save(bool isAr) {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'أدخل اسم المسجد أولاً' : 'Please enter the mosque name first',
          ),
        ),
      );
      return;
    }

    if (_mode == _EditorMode.polygon && _corners.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'حدّد ٣ زوايا على الأقل على حدود المسجد'
                : 'Tap at least 3 corners around the mosque boundary',
          ),
        ),
      );
      return;
    }

    final existing = widget.existingMosque;
    final id = existing?.id ?? 'custom_${DateTime.now().millisecondsSinceEpoch}';

    late final MosquePlace place;
    if (_mode == _EditorMode.polygon) {
      final geoPoints = _corners
          .map((p) => MosqueGeoPoint(lat: p.latitude, lng: p.longitude))
          .toList();
      final center = MosqueGeofenceEvaluator.polygonCentroid(geoPoints);
      place = MosquePlace(
        id: id,
        nameAr: name,
        nameEn: name,
        latitude: center.lat,
        longitude: center.lng,
        isCustom: true,
        polygon: geoPoints,
        source: 'custom',
        address: existing?.address,
      );
    } else {
      place = MosquePlace(
        id: id,
        nameAr: name,
        nameEn: name,
        latitude: _circleCenter.latitude,
        longitude: _circleCenter.longitude,
        isCustom: true,
        customRadiusMeters: _circleRadius,
        polygon: const [],
        source: 'custom',
        address: existing?.address,
      );
    }

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(place);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isAr = settings.isArabic;
    final isDark = settings.isDarkMode;
    final titleColor = isDark ? AppColors.goldLight : AppColors.deepForestOlive;
    final textColor = isDark ? AppColors.nightText : AppColors.darkCharcoal;
    final mutedColor = isDark ? AppColors.nightMuted : AppColors.mutedOlive;
    final panelBg = (isDark ? AppColors.nightCard : AppColors.warmOffWhite)
        .withValues(alpha: 0.96);

    final startTarget = widget.existingMosque != null
        ? LatLng(widget.existingMosque!.latitude, widget.existingMosque!.longitude)
        : widget.initialCenter;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingMosque != null
              ? (isAr ? 'تعديل حدود المسجد' : 'Edit Mosque Zone')
              : (isAr ? 'تحديد مسجد على الخريطة' : 'Outline Mosque on Map'),
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: startTarget,
              initialZoom: 18.2,
              minZoom: 5,
              maxZoom: 20,
              onMapReady: () {
                if (mounted) setState(() => _mapReady = true);
              },
              onTap: (_, point) => _handleMapTap(point),
            ),
            children: [
              // Tile Layers
              if (_layerStyle == _MapLayerStyle.satellite) ...[
                TileLayer(
                  urlTemplate:
                      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'com.sakina.app.sakina',
                  maxNativeZoom: 19,
                ),
                TileLayer(
                  urlTemplate:
                      'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'com.sakina.app.sakina',
                  maxNativeZoom: 19,
                ),
              ] else if (_layerStyle == _MapLayerStyle.streets)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sakina.app.sakina',
                  tileBuilder: isDark
                      ? (context, tileWidget, tile) => ColorFiltered(
                            colorFilter: _darkMapTileFilter,
                            child: tileWidget,
                          )
                      : null,
                )
              else
                TileLayer(
                  urlTemplate: isDark
                      ? 'https://a.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
                      : 'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sakina.app.sakina',
                ),

              // Polygon Preview
              if (_mode == _EditorMode.polygon && _corners.length >= 3)
                PolygonLayer(
                  polygons: [
                    Polygon(
                      points: _corners,
                      color: AppColors.mutedChampagneGold.withValues(alpha: 0.28),
                      borderColor: AppColors.goldLight,
                      borderStrokeWidth: 2.6,
                    ),
                  ],
                ),

              // Open Polyline before closing polygon
              if (_mode == _EditorMode.polygon && _corners.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _corners.length >= 3
                          ? [..._corners, _corners.first]
                          : _corners,
                      color: AppColors.goldLight,
                      strokeWidth: 2.6,
                    ),
                  ],
                ),

              // Circle Preview
              if (_mode == _EditorMode.circle)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _circleCenter,
                      radius: _circleRadius,
                      useRadiusInMeter: true,
                      color: AppColors.mutedChampagneGold.withValues(alpha: 0.26),
                      borderColor: AppColors.goldLight,
                      borderStrokeWidth: 2.5,
                    ),
                  ],
                ),

              // Markers (Corners / Circle Center / User Dot)
              MarkerLayer(
                markers: [
                  if (widget.userLocation != null)
                    Marker(
                      point: widget.userLocation!,
                      width: 24,
                      height: 24,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ),
                  if (_mode == _EditorMode.polygon)
                    ..._corners.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final pt = entry.value;
                      return Marker(
                        point: pt,
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _corners.removeAt(idx));
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.deepForestOlive,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.goldLight,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              isAr
                                  ? ArabicUtils.formatInt(idx + 1)
                                  : '${idx + 1}',
                              style: const TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  if (_mode == _EditorMode.circle)
                    Marker(
                      point: _circleCenter,
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.deepForestOlive,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.goldLight,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.mosque_rounded,
                          color: AppColors.goldLight,
                          size: 22,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Top Mode Switcher + Hint
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: panelBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.goldHairline),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          icon: Icons.pentagon_outlined,
                          label: isAr ? 'تحديد الزوايا' : 'Polygon Corners',
                          selected: _mode == _EditorMode.polygon,
                          isDark: isDark,
                          onTap: () =>
                              setState(() => _mode = _EditorMode.polygon),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _ModeTabButton(
                          icon: Icons.circle_outlined,
                          label: isAr ? 'تحديد دائرة' : 'Circle Zone',
                          selected: _mode == _EditorMode.circle,
                          isDark: isDark,
                          onTap: () =>
                              setState(() => _mode = _EditorMode.circle),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _mode == _EditorMode.polygon
                        ? (isAr
                            ? 'اضغط على زوايا المسجد (${ArabicUtils.formatInt(_corners.length)} نقاط) • اضغط على النقطة لحذفها'
                            : 'Tap mosque corners (${_corners.length} pts) • Tap a pin to remove')
                        : (isAr
                            ? 'اضغط على الخريطة لوضع مركز الدائرة حول المسجد'
                            : 'Tap the map to place the circle center'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.warmOffWhite,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Right-side Map Controls (Layer Switch, Zoom, My Location)
          PositionedDirectional(
            top: 112,
            end: 12,
            child: Column(
              children: [
                _EditorIconBtn(
                  icon: Icons.layers_rounded,
                  tooltip: isAr ? 'تبديل نوع الخريطة' : 'Switch Map Layer',
                  isDark: isDark,
                  onTap: () {
                    setState(() {
                      final values = _MapLayerStyle.values;
                      _layerStyle =
                          values[(_layerStyle.index + 1) % values.length];
                    });
                  },
                ),
                const SizedBox(height: 6),
                _EditorIconBtn(
                  icon: Icons.add_rounded,
                  tooltip: isAr ? 'تكبير' : 'Zoom in',
                  isDark: isDark,
                  onTap: () => _zoomBy(1),
                ),
                const SizedBox(height: 6),
                _EditorIconBtn(
                  icon: Icons.remove_rounded,
                  tooltip: isAr ? 'تصغير' : 'Zoom out',
                  isDark: isDark,
                  onTap: () => _zoomBy(-1),
                ),
                if (widget.userLocation != null) ...[
                  const SizedBox(height: 6),
                  _EditorIconBtn(
                    icon: Icons.my_location_rounded,
                    tooltip: isAr ? 'موقعي' : 'My Location',
                    isDark: isDark,
                    onTap: () {
                      _moveMap(widget.userLocation!, 18.5);
                      if (_mode == _EditorMode.circle) {
                        setState(() => _circleCenter = widget.userLocation!);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          // Bottom Save Panel
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: panelBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.goldHairline),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.30),
                      blurRadius: 16,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_mode == _EditorMode.polygon)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _corners.isEmpty
                                    ? null
                                    : () => setState(() => _corners.removeLast()),
                                icon: const Icon(Icons.undo_rounded, size: 17),
                                label: Text(isAr ? 'تراجع' : 'Undo'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: titleColor,
                                  side: const BorderSide(
                                    color: AppColors.goldHairline,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _corners.isEmpty
                                    ? null
                                    : () => setState(() => _corners.clear()),
                                icon: const Icon(
                                  Icons.delete_sweep_outlined,
                                  size: 17,
                                ),
                                label: Text(isAr ? 'مسح الكل' : 'Clear'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.warningAmber,
                                  side: const BorderSide(
                                    color: AppColors.goldHairline,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  isAr ? 'نصف قطر الدائرة:' : 'Circle Radius:',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  isAr
                                      ? '${ArabicUtils.formatInt(_circleRadius.round())} م'
                                      : '${_circleRadius.round()} m',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _circleRadius,
                              min: MosqueGeofenceEvaluator.minCustomRadiusMeters
                                  .toDouble(),
                              max: MosqueGeofenceEvaluator.maxCustomRadiusMeters
                                  .toDouble(),
                              divisions: 37,
                              activeColor: AppColors.mutedChampagneGold,
                              inactiveColor: mutedColor.withValues(alpha: 0.25),
                              onChanged: (v) =>
                                  setState(() => _circleRadius = v),
                            ),
                          ],
                        ),
                      ),
                    TextField(
                      controller: _nameController,
                      style: TextStyle(color: textColor, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'اسم المسجد (مثال: جامع الحي)'
                            : 'Mosque name (e.g. Al-Noor Mosque)',
                        prefixIcon: const Icon(
                          Icons.mosque_rounded,
                          color: AppColors.sandWarmGold,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? AppColors.nightSurface
                            : AppColors.softCardTint,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColors.goldHairline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColors.goldHairline),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: isDark
                              ? AppColors.goldLight
                              : AppColors.deepForestOlive,
                          foregroundColor: isDark
                              ? AppColors.deepForestOliveDark
                              : AppColors.goldLight,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _save(isAr),
                        icon: const Icon(Icons.check_circle_rounded, size: 19),
                        label: Text(
                          isAr
                              ? 'حفظ نطاق المسجد'
                              : 'Save Mosque Zone',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppColors.goldLight : AppColors.deepForestOlive)
        : Colors.transparent;
    final fg = selected
        ? (isDark ? AppColors.deepForestOliveDark : AppColors.goldLight)
        : (isDark ? AppColors.nightText : AppColors.deepForestOlive);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isDark;
  final VoidCallback onTap;

  const _EditorIconBtn({
    required this.icon,
    required this.tooltip,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: (isDark ? AppColors.nightCard : AppColors.softCardElevated)
          .withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(11),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              size: 20,
              color: isDark ? AppColors.goldLight : AppColors.deepForestOlive,
            ),
          ),
        ),
      ),
    );
  }
}
