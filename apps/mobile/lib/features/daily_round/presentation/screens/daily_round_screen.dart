import 'package:material_ui/material_ui.dart';

import '../../../../core/clock.dart';
import '../../../../core/telemetry/telemetry.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../../reminders/presentation/controllers/reminder_controller.dart';
import '../../domain/daily_round.dart';
import '../../domain/daily_round_repository.dart';
import '../controllers/daily_round_controller.dart';
import '../controllers/daily_round_state.dart';
import '../widgets/daily_round_badge.dart';
import '../widgets/failure_view.dart';
import '../widgets/full_time_view.dart';
import '../widgets/map/map_surface.dart';
import '../widgets/playing_view.dart';

/// The app's home: the daily round, one photo at a time. Owns the controller
/// that loads the round from [repository] and times guesses against [clock].
class DailyRoundScreen extends StatefulWidget {
  const DailyRoundScreen({
    super.key,
    required this.repository,
    required this.reminders,
    required this.mapSurfaceBuilder,
    this.clock = DateTime.now,
    this.telemetry = const NoopTelemetry(),
  });

  final DailyRoundRepository repository;
  final ReminderController reminders;

  /// Builds the map. Tests replace it, as a platform view cannot run there.
  final MapSurfaceBuilder mapSurfaceBuilder;
  final Clock clock;
  final Telemetry telemetry;

  @override
  State<DailyRoundScreen> createState() => _DailyRoundScreenState();
}

class _DailyRoundScreenState extends State<DailyRoundScreen> {
  late final DailyRoundController _controller = DailyRoundController(
    widget.repository,
    clock: widget.clock,
    onRoundFinished: _recordFinished,
    telemetry: widget.telemetry,
  )..load();

  void _recordFinished(DailyRound round) {
    final date = DateTime.tryParse(round.date);
    if (date == null) return;
    widget.reminders.roundFinished(
      DateTime.utc(date.year, date.month, date.day),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                context.l10n.appTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            const DailyRoundBadge(),
          ],
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => switch (_controller.state) {
            DailyRoundLoading() => Center(
              child: Semantics(
                label: context.l10n.loadingRound,
                child: const CircularProgressIndicator(),
              ),
            ),
            DailyRoundFailed(:final failure) => FailureView(
              failure: failure,
              onRetry: _controller.retry,
            ),
            final DailyRoundPlaying playing => PlayingView(
              state: playing,
              mapSurfaceBuilder: widget.mapSurfaceBuilder,
              onTick: _controller.tick,
              onPin: _controller.placePin,
              onYear: _controller.setYear,
              onLockIn: _controller.lockIn,
              onNext: _controller.next,
              onPhotoZoomed: _controller.photoZoomed,
              onAttributionOpened: _controller.attributionOpened,
            ),
            DailyRoundFinished(:final round, :final results) => FullTimeView(
              round: round,
              results: results,
              reminders: widget.reminders,
            ),
          },
        ),
      ),
    );
  }
}
