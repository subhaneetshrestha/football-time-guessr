import 'dart:async';

import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/config/map_config.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_colors_context.dart';
import '../../../domain/geo_point.dart';
import 'map_camera.dart';
import 'map_geojson.dart';
import 'map_layers.dart';
import 'map_surface.dart';

/// The MapLibre implementation of [MapSurfaceBuilder].
Widget buildMapLibreSurface(BuildContext context, MapSurfaceArgs args) =>
    MapLibreSurface(args: args);

/// A flat, pannable and zoomable map of OpenStreetMap data with the pin, the
/// answer and the line between them drawn on top. Rotation and tilt are off.
class MapLibreSurface extends StatefulWidget {
  const MapLibreSurface({super.key, required this.args});

  final MapSurfaceArgs args;

  @override
  State<MapLibreSurface> createState() => _MapLibreSurfaceState();
}

class _MapLibreSurfaceState extends State<MapLibreSurface> {
  MapLibreMapController? _controller;
  bool _styleReady = false;
  Timer? _loadTimer;

  MapSurfaceArgs get _args => widget.args;

  @override
  void initState() {
    super.initState();
    _loadTimer = Timer(MapCamera.loadTimeout, () => _args.onLoadFailed());
  }

  @override
  void didUpdateWidget(MapLibreSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.args;
    if (!_styleReady) return;
    if (old.pin != _args.pin || old.answer != _args.answer) _drawMarkers();
    if (old.answer == null && _args.answer != null) {
      _showAnswer();
    } else if (old.answer != null && _args.answer == null) {
      _showWorld();
    }
  }

  @override
  void dispose() {
    _loadTimer?.cancel();
    super.dispose();
  }

  Future<void> _onStyleLoaded(AppColors colors) async {
    final controller = _controller;
    if (controller == null) return;
    _loadTimer?.cancel();
    await installMapLayers(controller, colors);
    _styleReady = true;
    _args.onLoaded();
    await _drawMarkers();
    if (_args.answer != null) await _showAnswer();
  }

  Future<void> _drawMarkers() async {
    final controller = _controller;
    if (controller == null) return;
    final (pin, answer) = (_args.pin, _args.answer);
    await controller.setGeoJsonSource(
      MapIds.markersSource,
      markersGeoJson(pin: pin, answer: answer),
    );
    await controller.setGeoJsonSource(
      MapIds.arcSource,
      arcGeoJson(pin: pin, answer: answer),
    );
  }

  Future<void> _showAnswer() async {
    final answer = _args.answer;
    if (answer == null) return;
    await _controller?.animateCamera(fitCamera(_args.pin, answer));
  }

  Future<void> _showWorld() async {
    await _controller?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(MapCamera.worldCenter.lat, MapCamera.worldCenter.lng),
          zoom: MapCamera.worldZoom,
        ),
      ),
    );
  }

  void _onCameraIdle() {
    final target = _controller?.cameraPosition?.target;
    if (target == null) return;
    _args.onCenterChanged(
      GeoPoint.wrapped(lat: target.latitude, lng: target.longitude),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MapLibreMap(
      styleString: MapConfig.styleUrl,
      initialCameraPosition: CameraPosition(
        target: LatLng(MapCamera.worldCenter.lat, MapCamera.worldCenter.lng),
        zoom: MapCamera.worldZoom,
      ),
      onMapCreated: (controller) => _controller = controller,
      onStyleLoadedCallback: () => _onStyleLoaded(colors),
      onMapClick: (_, at) => _args.onTap?.call(
        GeoPoint.wrapped(lat: at.latitude, lng: at.longitude),
      ),
      onCameraIdle: _onCameraIdle,
      trackCameraPosition: true,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
      attributionEnabled: true,
      gestureRecognizers: mapGestureRecognizers,
    );
  }
}
