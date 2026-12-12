import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';

/// Picks a year between [min] and [max] with a slider and -1/+1 steppers.
/// A null [onChanged] locks it. Once the answer is known, [answer] puts an
/// orange marker at that year on the track.
class YearSlider extends StatelessWidget {
  const YearSlider({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    this.answer,
  });

  final int min;
  final int max;
  final int value;
  final ValueChanged<int>? onChanged;
  final int? answer;

  /// Years labelled under the track, evenly spaced from [min] to [max].
  static const _tickCount = 5;

  /// The slider insets its track by the overlay radius; the marker follows.
  static const _trackInset = AppSpacing.space5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final onChanged = this.onChanged;
    final answer = this.answer;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: l10n.previousYear,
              icon: const Icon(Icons.remove),
              onPressed: onChanged == null || value <= min
                  ? null
                  : () => onChanged(value - 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
              ),
              child: Text(l10n.yearValue(value), style: text.displaySmall),
            ),
            IconButton(
              tooltip: l10n.nextYear,
              icon: const Icon(Icons.add),
              onPressed: onChanged == null || value >= max
                  ? null
                  : () => onChanged(value + 1),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: colors.pitch,
                  inactiveTrackColor: colors.line,
                  thumbColor: colors.yellowCard,
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: _trackInset,
                  ),
                ),
                child: Semantics(
                  label: l10n.yearSliderLabel,
                  child: Slider(
                    min: min.toDouble(),
                    max: max.toDouble(),
                    divisions: max > min ? max - min : null,
                    value: value.toDouble(),
                    onChanged: onChanged == null || max == min
                        ? null
                        : (year) => onChanged(year.round()),
                  ),
                ),
              ),
              if (answer != null && max > min)
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final share = (answer - min) / (max - min);
                      final x =
                          _trackInset +
                          share * (box.maxWidth - 2 * _trackInset);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: x,
                            top: -AppSpacing.space5,
                            child: FractionalTranslation(
                              translation: const Offset(-0.5, 0),
                              child: _AnswerMarker(year: answer),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _trackInset),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < _tickCount; i++)
                  Text(
                    '${(min + (max - min) * i / (_tickCount - 1)).round()}',
                    style: text.labelMedium?.copyWith(color: colors.inkMuted),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AnswerMarker extends StatelessWidget {
  const _AnswerMarker({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      label: context.l10n.answerMarkerLabel(year),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.cornerFlag,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: AppSpacing.space1 / 2,
          ),
          child: Text(
            '$year',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: colors.onFlag),
          ),
        ),
      ),
    );
  }
}
