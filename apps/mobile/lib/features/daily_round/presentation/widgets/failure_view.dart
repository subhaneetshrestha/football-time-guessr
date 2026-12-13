import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/failure.dart';

/// The round could not be loaded. [onRetry] tries again.
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space4,
          children: [
            Text(
              l10n.failureTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            Text(
              switch (failure) {
                NetworkFailure() || ServerFailure() => l10n.failureNetwork,
                InvalidDataFailure() => l10n.failureInvalidData,
              },
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            AppButton(label: l10n.retry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
