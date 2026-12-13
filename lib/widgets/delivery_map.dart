import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import '../data/models.dart';
import 'route_map.dart';

/// Real street map (OpenStreetMap raster tiles via flutter_map) for the order
/// tracker: restaurant and delivery pins, the route, and a rider that advances
/// with the order status.
///
/// If tiles cannot be fetched — offline, blocked network, tile server down —
/// the widget keeps the schematic route card instead of showing an empty box.
class DeliveryMapCard extends StatefulWidget {
  const DeliveryMapCard({
    super.key,
    required this.restaurant,
    required this.destination,
    required this.progress,
    required this.restaurantLabel,
    required this.addressLabel,
    required this.riderLabel,
    required this.note,
    required this.offlineNote,
    this.route,
    this.height = 200,
    this.tileUrlTemplate = _osmTemplate,
    this.attribution = '© OpenStreetMap contributors',
    this.tileProvider,
    this.skipPreflight = false,
  });

  static const String _osmTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final GeoPoint restaurant;
  final GeoPoint destination;

  /// 0 (just placed) → 1 (delivered).
  final double progress;

  /// Optional real geometry (a routing service or the courier app can fill it).
  /// When null the line is drawn straight between the two points.
  final List<GeoPoint>? route;

  final String restaurantLabel;
  final String addressLabel;
  final String riderLabel;
  final String note;
  final String offlineNote;
  final double height;
  final String tileUrlTemplate;
  final String attribution;

  /// Test seams: serve tiles from disk and skip the connectivity check.
  final TileProvider? tileProvider;
  final bool skipPreflight;

  /// Process-wide test seams, used by the screenshot harness (which has no
  /// network) to render the real map from pre-fetched tiles.
  @visibleForTesting
  static TileProvider? debugTileProvider;
  @visibleForTesting
  static String? debugTileUrlTemplate;
  @visibleForTesting
  static bool debugSkipPreflight = false;
  @visibleForTesting
  static double? debugInitialZoom;

  @override
  State<DeliveryMapCard> createState() => _DeliveryMapCardState();
}

enum _MapState { checking, live, fallback }

class _DeliveryMapCardState extends State<DeliveryMapCard> {
  _MapState _state = _MapState.checking;
  int _tileErrors = 0;
  Timer? _watchdog;

  List<LatLng> get _points => (widget.route ?? <GeoPoint>[widget.restaurant, widget.destination])
      .map((GeoPoint p) => LatLng(p.lat, p.lng))
      .toList();

  @override
  void initState() {
    super.initState();
    if (widget.skipPreflight || DeliveryMapCard.debugSkipPreflight) {
      _state = _MapState.live;
      return;
    }
    _preflight();
    _watchdog = Timer(const Duration(seconds: 4), () {
      if (mounted && _state == _MapState.checking) {
        setState(() => _state = _MapState.fallback);
      }
    });
  }

  /// One small request decides whether the tile server is reachable, so we
  /// never sit on a grey grid waiting for tiles that will not arrive.
  Future<void> _preflight() async {
    final ({int z, int x, int y}) tile = _tileFor(widget.destination, 15);
    final String url = widget.tileUrlTemplate
        .replaceAll('{z}', '${tile.z}')
        .replaceAll('{x}', '${tile.x}')
        .replaceAll('{y}', '${tile.y}');
    try {
      final http.Response response = await http
          .get(Uri.parse(url), headers: <String, String>{'User-Agent': 'alsharq-app/2.0'})
          .timeout(const Duration(milliseconds: 3500));
      if (!mounted) return;
      setState(() => _state = response.statusCode == 200 ? _MapState.live : _MapState.fallback);
    } catch (_) {
      if (mounted) setState(() => _state = _MapState.fallback);
    }
  }

  void _onTileError(TileImage tile, Object error, StackTrace? stack) {
    _tileErrors++;
    if (_tileErrors >= 6 && mounted && _state != _MapState.fallback) {
      setState(() => _state = _MapState.fallback);
    }
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    super.dispose();
  }

  @override
  bool get _hasTwoPoints =>
      (widget.route ?? <GeoPoint>[widget.restaurant, widget.destination]).length >= 2 &&
      _distance(LatLng(widget.restaurant.lat, widget.restaurant.lng),
              LatLng(widget.destination.lat, widget.destination.lng)) >
          0;

  @override
  Widget build(BuildContext context) {
    final bool live = _state == _MapState.live && _hasTwoPoints;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: live ? _map(context) : _schematic()),
            if (_state == _MapState.fallback)
              Positioned(
                top: 10,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.cloud_off_rounded, size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        widget.offlineNote,
                        style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _schematic() => DeliveryRouteMap(
        progress: widget.progress,
        restaurantLabel: widget.restaurantLabel,
        addressLabel: widget.addressLabel,
        riderLabel: widget.riderLabel,
        note: widget.note,
        height: widget.height,
      );

  Widget _map(BuildContext context) {
    final List<LatLng> points = _points;
    final List<LatLng> travelled = _slice(points, widget.progress);
    final LatLng rider = travelled.isEmpty ? points.first : travelled.last;

    return FlutterMap(
      options: MapOptions(
        initialCenter: DeliveryMapCard.debugInitialZoom == null
            ? const LatLng(0, 0)
            : LatLng(
                (points.first.latitude + points.last.latitude) / 2,
                (points.first.longitude + points.last.longitude) / 2,
              ),
        initialZoom: DeliveryMapCard.debugInitialZoom ?? 13,
        initialCameraFit: DeliveryMapCard.debugInitialZoom != null
            ? null
            : CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(points),
                padding: const EdgeInsets.all(42),
                maxZoom: 16,
              ),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        backgroundColor: AppColors.surfaceAlt,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: DeliveryMapCard.debugTileUrlTemplate ?? widget.tileUrlTemplate,
          userAgentPackageName: 'com.alsharq.app',
          maxNativeZoom: 19,
          tileProvider: widget.tileProvider ?? DeliveryMapCard.debugTileProvider,
          errorTileCallback: _onTileError,
        ),
        PolylineLayer(
          polylines: <Polyline>[
            Polyline(
              points: points,
              color: AppColors.stroke,
              strokeWidth: 5,
              borderColor: AppColors.bg.withValues(alpha: 0.55),
              borderStrokeWidth: 1,
            ),
            if (travelled.length > 1)
              Polyline(
                points: travelled,
                color: AppColors.gold,
                strokeWidth: 5,
                borderColor: AppColors.bg.withValues(alpha: 0.35),
                borderStrokeWidth: 1,
              ),
          ],
        ),
        MarkerLayer(
          markers: <Marker>[
            Marker(
              point: points.first,
              width: 108,
              height: 30,
              child: _pin(Icons.storefront_rounded, widget.restaurantLabel, AppColors.gold),
            ),
            Marker(
              point: points.last,
              width: 108,
              height: 30,
              child: _pin(Icons.home_rounded, widget.addressLabel, AppColors.success),
            ),
            Marker(
              point: rider,
              width: 30,
              height: 30,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bg, width: 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 8),
                  ],
                ),
                child: const Icon(Icons.delivery_dining_rounded, size: 16, color: AppColors.ink),
              ),
            ),
          ],
        ),
        SimpleAttributionWidget(
          source: Text(
            widget.attribution,
            style: const TextStyle(fontSize: 8, color: AppColors.text),
          ),
          backgroundColor: AppColors.bg.withValues(alpha: 0.62),
        ),
      ],
    );
  }

  Widget _pin(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  /// First [fraction] of the polyline, with a point interpolated at the head.
  static List<LatLng> _slice(List<LatLng> points, double fraction) {
    if (points.length < 2) return points;
    final List<double> lengths = <double>[];
    double total = 0;
    for (int i = 1; i < points.length; i++) {
      final double d = _distance(points[i - 1], points[i]);
      lengths.add(d);
      total += d;
    }
    if (total == 0) return <LatLng>[points.first];
    double remaining = total * fraction.clamp(0.0, 1.0);
    final List<LatLng> out = <LatLng>[points.first];
    for (int i = 0; i < lengths.length; i++) {
      final double segment = lengths[i];
      if (remaining >= segment) {
        out.add(points[i + 1]);
        remaining -= segment;
        continue;
      }
      final double t = segment == 0 ? 0 : remaining / segment;
      out.add(_lerp(points[i], points[i + 1], t));
      break;
    }
    return out;
  }

  static LatLng _lerp(LatLng a, LatLng b, double t) =>
      LatLng(a.latitude + (b.latitude - a.latitude) * t, a.longitude + (b.longitude - a.longitude) * t);

  static double _distance(LatLng a, LatLng b) {
    final double dx =
        (b.longitude - a.longitude) * math.cos((a.latitude + b.latitude) / 2 * math.pi / 180);
    final double dy = b.latitude - a.latitude;
    return math.sqrt(dx * dx + dy * dy);
  }

  static ({int z, int x, int y}) _tileFor(GeoPoint point, int z) {
    final int n = 1 << z;
    final double latRad = point.lat * math.pi / 180;
    final int x = ((point.lng + 180) / 360 * n).floor();
    final int y = ((1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) / 2 * n).floor();
    return (z: z, x: x, y: y);
  }
}
