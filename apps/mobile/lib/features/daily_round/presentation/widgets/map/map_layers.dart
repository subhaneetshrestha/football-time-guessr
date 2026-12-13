import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../domain/geo_point.dart';
import 'map_camera.dart';
import 'map_geojson.dart';

/// The map takes every drag that starts on it, so panning it never scrolls
/// the page underneath.
final Set<Factory<OneSequenceGestureRecognizer>> mapGestureRecognizers = {
  Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
};

const _markerRadius = 9.0;
const _answerRadius = 12.0;
const _markerStrokeWidth = 3.0;
const _arcWidth = 3.0;

/// A style colour string for [color]. MapLibre styles take CSS colours.
String _css(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

dynamic _byKind({required Object answer, required Object pin}) => [
  'match',
  ['get', MapIds.kindProperty],
  MapIds.answerKind,
  answer,
  pin,
];

/// Adds the sources and layers the pin, the answer and the arc are drawn with.
/// The pin is a yellow card and the answer a corner flag, so they differ in
/// colour and size.
Future<void> installMapLayers(
  MapLibreMapController controller,
  AppColors colors,
) async {
  await controller.addGeoJsonSource(MapIds.arcSource, arcGeoJson());
  await controller.addGeoJsonSource(MapIds.markersSource, markersGeoJson());
  await controller.addLineLayer(
    MapIds.arcSource,
    MapIds.arcLayer,
    LineLayerProperties(
      lineColor: _css(colors.ink),
      lineWidth: _arcWidth,
      lineCap: 'round',
      lineJoin: 'round',
    ),
  );
  await controller.addCircleLayer(
    MapIds.markersSource,
    MapIds.markersLayer,
    CircleLayerProperties(
      circleColor: _byKind(
        answer: _css(colors.cornerFlag),
        pin: _css(colors.yellowCard),
      ),
      circleStrokeColor: _byKind(
        answer: _css(colors.cornerFlagEdge),
        pin: _css(colors.yellowCardEdge),
      ),
      circleRadius: _byKind(answer: _answerRadius, pin: _markerRadius),
      circleStrokeWidth: _markerStrokeWidth,
    ),
  );
}

/// The camera move that shows the answer. With a pin it frames both, unless
/// they are so close that framing would zoom past [MapCamera.maxFitZoom].
CameraUpdate fitCamera(GeoPoint? pin, GeoPoint answer) {
  if (pin == null || pin.distanceKmTo(answer) < MapCamera.closePairKm) {
    // Halfway by the short way round, so a pair across the antimeridian
    // does not average to the far side of the world.
    final centre = pin == null
        ? answer
        : GeoPoint.wrapped(
            lat: (pin.lat + answer.lat) / 2,
            lng: answer.lng + normalizeLongitude(pin.lng - answer.lng) / 2,
          );
    return CameraUpdate.newLatLngZoom(
      LatLng(centre.lat, centre.lng),
      MapCamera.maxFitZoom,
    );
  }
  final south = pin.lat < answer.lat ? pin.lat : answer.lat;
  final north = pin.lat < answer.lat ? answer.lat : pin.lat;
  final west = pin.lng < answer.lng ? pin.lng : answer.lng;
  final east = pin.lng < answer.lng ? answer.lng : pin.lng;
  return CameraUpdate.newLatLngBounds(
    LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    ),
    left: MapCamera.fitPadding,
    top: MapCamera.fitPadding,
    right: MapCamera.fitPadding,
    bottom: MapCamera.fitPadding,
  );
}
