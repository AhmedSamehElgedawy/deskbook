import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../location/geo_position.dart';
import '../theme/app_colors.dart';

const String kMapUserAgentPackage = 'com.example.deskbook';

class AppMap extends StatefulWidget {
  const AppMap({
    super.key,
    required this.center,
    this.zoom = 15,
    this.pin,
    this.controller,
    this.onTap,
    this.showZoomControls = true,
  });

  final GeoPosition center;
  final double zoom;
  final GeoPosition? pin;

  final MapController? controller;
  final ValueChanged<GeoPosition>? onTap;
  final bool showZoomControls;

  static final LatLngBounds egyptBounds = LatLngBounds(
    const LatLng(21.5, 24.5),
    const LatLng(32.0, 37.5),
  );
  static const double minZoom = 6;
  static const double maxZoom = 19;

  static bool isInEgypt(GeoPosition position) =>
      egyptBounds.contains(LatLng(position.latitude, position.longitude));

  @override
  State<AppMap> createState() => _AppMapState();
}

class _AppMapState extends State<AppMap> {
  MapController? _owned;

  MapController get _controller =>
      widget.controller ?? (_owned ??= MapController());

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  void _zoomBy(double delta) {
    final camera = _controller.camera;
    final next = (camera.zoom + delta)
        .clamp(AppMap.minZoom, AppMap.maxZoom)
        .toDouble();
    _controller.move(camera.center, next);
  }

  @override
  Widget build(BuildContext context) {
    final tapped = widget.onTap;
    final marker = widget.pin;
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: LatLng(
                widget.center.latitude,
                widget.center.longitude,
              ),
              initialZoom: widget.zoom,
              minZoom: AppMap.minZoom,
              maxZoom: AppMap.maxZoom,
              cameraConstraint: CameraConstraint.contain(
                bounds: AppMap.egyptBounds,
              ),
              interactionOptions: InteractionOptions(
                flags:
                    InteractiveFlag.drag |
                    InteractiveFlag.pinchZoom |
                    InteractiveFlag.pinchMove |
                    InteractiveFlag.doubleTapZoom |
                    InteractiveFlag.scrollWheelZoom |
                    InteractiveFlag.flingAnimation,
              ),
              onTap: tapped == null
                  ? null
                  : (tapPosition, point) =>
                        tapped(GeoPosition(point.latitude, point.longitude)),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: kMapUserAgentPackage,
                maxZoom: AppMap.maxZoom,
                maxNativeZoom: AppMap.maxZoom.toInt(),
                panBuffer: 0,
              ),
              if (marker != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(marker.latitude, marker.longitude),
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              const Align(
                alignment: Alignment.bottomRight,
                child: _OsmCredit(),
              ),
            ],
          ),
        ),
        if (widget.showZoomControls)
          Positioned(
            right: 12,
            bottom: 40,
            child: _ZoomControls(
              onZoomIn: () => _zoomBy(1),
              onZoomOut: () => _zoomBy(-1),
            ),
          ),
      ],
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({required this.onZoomIn, required this.onZoomOut});

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.core),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Zoom in',
            icon: const Icon(Icons.add),
            onPressed: onZoomIn,
          ),
          const SizedBox(width: 28, child: Divider(height: 1)),
          IconButton(
            tooltip: 'Zoom out',
            icon: const Icon(Icons.remove),
            onPressed: onZoomOut,
          ),
        ],
      ),
    );
  }
}

class _OsmCredit extends StatelessWidget {
  const _OsmCredit();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xCCFFFFFF),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(6)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            '\u00A9 OpenStreetMap contributors',
            style: TextStyle(fontSize: 11, color: Colors.black87),
          ),
        ),
      ),
    );
  }
}
