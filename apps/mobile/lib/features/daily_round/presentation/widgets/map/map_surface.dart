import 'package:material_ui/material_ui.dart';

import '../../../domain/geo_point.dart';

/// What the map surface needs from the screen around it. The surface draws
/// the map and reports back through these callbacks, and knows nothing else
/// about the round.
class MapSurfaceArgs {
  const MapSurfaceArgs({
    required this.pin,
    required this.answer,
    required this.onTap,
    required this.onCenterChanged,
    required this.onLoaded,
    required this.onLoadFailed,
  });

  /// The player's guess, or null before the first tap.
  final GeoPoint? pin;

  /// The venue, shown once the guess is over.
  final GeoPoint? answer;

  /// A tap on the map, longitude already wrapped. Null while locked.
  final ValueChanged<GeoPoint>? onTap;

  /// Where the camera rests after it moves.
  final ValueChanged<GeoPoint> onCenterChanged;
  final VoidCallback onLoaded;
  final VoidCallback onLoadFailed;
}

/// Builds the map itself. The app passes the MapLibre one. A test passes a
/// stand-in, because a platform view cannot run in a widget test.
typedef MapSurfaceBuilder = Widget Function(
  BuildContext context,
  MapSurfaceArgs args,
);
