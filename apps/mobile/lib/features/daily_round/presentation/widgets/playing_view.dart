import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/geo_point.dart';
import '../../domain/guess_duration.dart';
import '../../domain/round_photo.dart';
import '../controllers/daily_round_state.dart';
import '../controllers/round_phase.dart';
import '../controllers/round_scoring.dart';
import 'gloom_backdrop.dart';
import 'guess_actions.dart';
import 'photo_heading.dart';
import 'photo_panel.dart';
import 'map/map_surface.dart';
import 'map/world_map.dart';
import 'reveal_card.dart';
import 'round_ticker.dart';
import 'round_tracker.dart';
import 'year_slider.dart';

/// One photo of the round, in whichever phase it is in. The clock ticks while
/// this is on screen so the countdown repaints and a timeout shows promptly.
class PlayingView extends StatefulWidget {
  const PlayingView({
    super.key,
    required this.state,
    required this.mapSurfaceBuilder,
    required this.onTick,
    required this.onPin,
    required this.onYear,
    required this.onLockIn,
    required this.onNext,
    required this.onPhotoZoomed,
    required this.onAttributionOpened,
  });

  final DailyRoundPlaying state;
  final MapSurfaceBuilder mapSurfaceBuilder;
  final VoidCallback onTick;
  final ValueChanged<GeoPoint> onPin;
  final ValueChanged<int> onYear;
  final VoidCallback onLockIn;
  final VoidCallback onNext;
  final VoidCallback onPhotoZoomed;
  final VoidCallback onAttributionOpened;

  @override
  State<PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<PlayingView> {
  static const _scrollDuration = Duration(milliseconds: 300);

  final _scroll = ScrollController();

  /// A finger is down on a zoomed photo: the drag pans it, not the page.
  bool _photoGrabbed = false;

  DailyRoundPlaying get state => widget.state;

  @override
  void didUpdateWidget(PlayingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.state;
    if (state.index != old.index) {
      _scroll.jumpTo(0);
    } else if (state.phase is Settled && old.phase is Guessing) {
      // The answer and the next button sit below the fold on small screens.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: _scrollDuration,
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final round = state.round;
    final photo = state.photo;
    final phase = state.phase;
    final nextLabel = state.isLastPhoto ? l10n.seeFullTime : l10n.nextPhoto;
    // Everything that differs between guessing and settled, decided once.
    final (
      caption: String caption,
      remaining: Duration? remaining,
      answer: RoundPhoto? answer,
      onPin: ValueChanged<GeoPoint>? onPin,
      onYear: ValueChanged<int>? onYear,
      actions: Widget actions,
    ) = switch (phase) {
      Guessing(:final pin, :final remaining) => (
        caption: l10n.guessCaption,
        remaining: remaining,
        answer: null,
        onPin: widget.onPin,
        onYear: widget.onYear,
        actions: GuessActions(hasPin: pin != null, onLockIn: widget.onLockIn),
      ),
      Settled(:final timedOut) && final Settled settled => (
        caption: photo.title,
        remaining: null,
        answer: photo,
        onPin: null,
        onYear: null,
        actions: RevealCard(
          photo: photo,
          score: scoreSettled(photo, settled),
          pointsBefore: totalPoints(scoreResults(round, state.results)),
          timedOut: timedOut,
          nextLabel: nextLabel,
          onNext: widget.onNext,
        ),
      ),
    };
    return RoundTicker(
      onTick: widget.onTick,
      child: Stack(
        children: [
          if (phase case Settled(timedOut: true)) const GloomBackdrop(),
          ListView(
            controller: _scroll,
            physics: _photoGrabbed
                ? const NeverScrollableScrollPhysics()
                : null,
            padding: const EdgeInsets.all(AppSpacing.space4).copyWith(
              bottom: AppSpacing.space4 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              RoundTracker(total: round.photos.length, current: state.index),
              const SizedBox(height: AppSpacing.space4),
              PhotoPanel(
                photo: photo,
                number: state.index + 1,
                caption: caption,
                settled: answer != null,
                onZoomed: widget.onPhotoZoomed,
                onAttributionOpened: widget.onAttributionOpened,
                onZoomedGrab: (grabbed) =>
                    setState(() => _photoGrabbed = grabbed),
              ),
              const SizedBox(height: AppSpacing.space4),
              PhotoHeading(
                number: state.index + 1,
                photoCount: round.photos.length,
                remaining: remaining,
                guessTime: guessDuration,
              ),
              const SizedBox(height: AppSpacing.space4),
              WorldMap(
                surfaceBuilder: widget.mapSurfaceBuilder,
                pin: phase.pin,
                answer: answer?.location,
                onPinPlaced: onPin,
              ),
              YearSlider(
                min: round.startYear,
                max: round.endYear,
                value: phase.year,
                answer: answer?.year,
                onChanged: onYear,
              ),
              const SizedBox(height: AppSpacing.space4),
              actions,
            ],
          ),
        ],
      ),
    );
  }
}
