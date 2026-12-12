import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/guess_duration.dart';
import '../controllers/daily_round_controller.dart';
import '../controllers/daily_round_state.dart';
import '../controllers/round_phase.dart';
import 'gloom_backdrop.dart';
import 'guess_actions.dart';
import 'photo_heading.dart';
import 'photo_panel.dart';
import 'pitch_map.dart';
import 'reveal_card.dart';
import 'round_ticker.dart';
import 'round_tracker.dart';
import 'year_slider.dart';

/// One photo of the round, in whichever phase it is in. The clock ticks while
/// this is on screen so the countdown repaints and a timeout shows promptly.
class PlayingView extends StatefulWidget {
  const PlayingView({super.key, required this.state, required this.controller});

  final DailyRoundPlaying state;
  final DailyRoundController controller;

  @override
  State<PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<PlayingView> {
  static const _scrollDuration = Duration(milliseconds: 300);

  final _scroll = ScrollController();

  /// A finger is down on a zoomed photo: the drag pans it, not the page.
  bool _photoGrabbed = false;

  DailyRoundPlaying get state => widget.state;
  DailyRoundController get controller => widget.controller;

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
    final guessing = phase is Guessing;
    final nextLabel = state.isLastPhoto ? l10n.seeFullTime : l10n.nextPhoto;
    return RoundTicker(
      onTick: controller.tick,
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
                caption: guessing ? l10n.guessCaption : photo.title,
                settled: !guessing,
                onZoomedGrab: (grabbed) =>
                    setState(() => _photoGrabbed = grabbed),
              ),
              const SizedBox(height: AppSpacing.space4),
              PhotoHeading(
                number: state.index + 1,
                photoCount: round.photos.length,
                remaining: guessing ? controller.remaining : null,
                guessTime: guessDuration,
              ),
              const SizedBox(height: AppSpacing.space4),
              PitchMap(
                pin: phase.pin,
                answer: guessing ? null : photo.location,
                onPinPlaced: guessing ? controller.placePin : null,
              ),
              YearSlider(
                min: round.startYear,
                max: round.endYear,
                value: phase.year,
                answer: guessing ? null : photo.year,
                onChanged: guessing ? controller.setYear : null,
              ),
              const SizedBox(height: AppSpacing.space4),
              switch (phase) {
                Guessing(:final pin) => GuessActions(
                  hasPin: pin != null,
                  onLockIn: controller.lockIn,
                ),
                Settled(:final timedOut) => RevealCard(
                  photo: photo,
                  timedOut: timedOut,
                  nextLabel: nextLabel,
                  onNext: controller.next,
                ),
              },
            ],
          ),
        ],
      ),
    );
  }
}
