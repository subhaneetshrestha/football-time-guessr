/// Why loading the daily round failed. The values are the `reason` property
/// in `docs/telemetry.md`.
enum LoadFailureReason {
  network('network'),
  server('server'),
  invalidResponse('invalid_response');

  const LoadFailureReason(this.value);

  final String value;
}

/// One analytics event from `docs/telemetry.md`. Add a row there before
/// adding a class here.
sealed class TelemetryEvent {
  const TelemetryEvent();

  String get name;
  Map<String, Object> get properties;
}

final class RoundStarted extends TelemetryEvent {
  const RoundStarted({required this.roundDate, required this.photoCount});

  final String roundDate;
  final int photoCount;

  @override
  String get name => 'round_started';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'photo_count': photoCount,
  };
}

final class RoundLoadFailed extends TelemetryEvent {
  const RoundLoadFailed(this.reason);

  final LoadFailureReason reason;

  @override
  String get name => 'round_load_failed';

  @override
  Map<String, Object> get properties => {'reason': reason.value};
}

final class RoundLoadRetried extends TelemetryEvent {
  const RoundLoadRetried();

  @override
  String get name => 'round_load_retried';

  @override
  Map<String, Object> get properties => const {};
}

final class GuessLockedIn extends TelemetryEvent {
  const GuessLockedIn({
    required this.roundDate,
    required this.photoIndex,
    required this.secondsLeft,
  });

  final String roundDate;
  final int photoIndex;
  final int secondsLeft;

  @override
  String get name => 'guess_locked_in';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'photo_index': photoIndex,
    'seconds_left': secondsLeft,
  };
}

final class GuessTimedOut extends TelemetryEvent {
  const GuessTimedOut({
    required this.roundDate,
    required this.photoIndex,
    required this.hadPin,
  });

  final String roundDate;
  final int photoIndex;
  final bool hadPin;

  @override
  String get name => 'guess_timed_out';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'photo_index': photoIndex,
    'had_pin': hadPin,
  };
}

final class PhotoZoomed extends TelemetryEvent {
  const PhotoZoomed({required this.roundDate, required this.photoIndex});

  final String roundDate;
  final int photoIndex;

  @override
  String get name => 'photo_zoomed';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'photo_index': photoIndex,
  };
}

final class AttributionOpened extends TelemetryEvent {
  const AttributionOpened({required this.roundDate, required this.photoIndex});

  final String roundDate;
  final int photoIndex;

  @override
  String get name => 'attribution_opened';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'photo_index': photoIndex,
  };
}

final class RoundCompleted extends TelemetryEvent {
  const RoundCompleted({
    required this.roundDate,
    required this.lockedInCount,
    required this.timedOutCount,
  });

  final String roundDate;
  final int lockedInCount;
  final int timedOutCount;

  @override
  String get name => 'round_completed';

  @override
  Map<String, Object> get properties => {
    'round_date': roundDate,
    'locked_in_count': lockedInCount,
    'timed_out_count': timedOutCount,
  };
}
