import '../../../domain/geo_point.dart';

/// Where the camera looks and how far it may zoom.
abstract final class MapCamera {
  /// The whole world, in view before a guess is over.
  static const worldCenter = GeoPoint(lat: 20, lng: 0);
  static const worldZoom = 0.6;

  /// Closest the camera goes when it frames the answer.
  static const maxFitZoom = 14.0;

  /// Two points closer than this (km) are framed at [maxFitZoom], not fitted.
  static const closePairKm = 1.0;

  /// Room (logical pixels) kept around the pin and answer when fitting both.
  static const fitPadding = 48.0;

  /// A style that has not loaded by now is reported as failed.
  static const loadTimeout = Duration(seconds: 15);
}
