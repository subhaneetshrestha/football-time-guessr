import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/round_photo.dart';
import '../../domain/score.dart';
import 'red_card_drop.dart';
import 'score_breakdown.dart';

/// The answer for a photo whose guess is over, with the button that moves on.
/// Only built after the guess ends, because the title and description name the
/// match. It also shows how the guess scored. When [timedOut], a red "Time's up" heading and a red card replace
/// "The answer" and the player must tap [nextLabel] themselves.
class RevealCard extends StatelessWidget {
  const RevealCard({
    super.key,
    required this.photo,
    required this.score,
    required this.pointsBefore,
    required this.timedOut,
    required this.nextLabel,
    required this.onNext,
  });

  final RoundPhoto photo;
  final PhotoScore score;

  /// Points the round had earned before this photo.
  final int pointsBefore;
  final bool timedOut;
  final String nextLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: timedOut ? AppSpacing.space5 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.space4),
            decoration: BoxDecoration(
              color: colors.tintOrange,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: [
                BoxShadow(
                  color: colors.cornerFlagEdge,
                  offset: const Offset(0, AppSpacing.space1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.space1,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    timedOut ? l10n.timeUpTitle : l10n.answerTitle,
                    style: text.displaySmall?.copyWith(
                      color: timedOut ? colors.redCard : colors.ink,
                    ),
                  ),
                ),
                if (timedOut)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.timeUpMessage,
                      style: text.bodySmall?.copyWith(color: colors.inkMuted),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space2),
                  child: Text(
                    l10n.answerYearVenue(photo.year, photo.venueName),
                    style: text.titleLarge,
                  ),
                ),
                Text(photo.title, style: text.bodyLarge),
                Text(
                  photo.description,
                  style: text.bodySmall?.copyWith(color: colors.inkMuted),
                ),
                const SizedBox(height: AppSpacing.space2),
                ScoreBreakdown(
                  score: score,
                  roundTotal: pointsBefore + score.points,
                ),
                const SizedBox(height: AppSpacing.space3),
                AppButton(label: nextLabel, onPressed: onNext),
              ],
            ),
          ),
          if (timedOut)
            const Positioned(
              top: -AppSpacing.space5,
              right: AppSpacing.space5,
              child: ExcludeSemantics(child: RedCardDrop()),
            ),
        ],
      ),
    );
  }
}
