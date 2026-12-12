import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../l10n/l10n_context.dart';
import 'countdown.dart';

/// "Photo 3 of 10", with the countdown beside it while the guess is open.
class PhotoHeading extends StatelessWidget {
  const PhotoHeading({
    super.key,
    required this.number,
    required this.photoCount,
    required this.remaining,
    required this.guessTime,
  });

  final int number;
  final int photoCount;

  /// Time left, or null once the guess is over.
  final Duration? remaining;
  final Duration guessTime;

  @override
  Widget build(BuildContext context) {
    final remaining = this.remaining;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            context.l10n.photoProgress(number, photoCount),
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(color: context.colors.inkPitch),
          ),
        ),
        if (remaining != null)
          Countdown(remaining: remaining, total: guessTime),
      ],
    );
  }
}
