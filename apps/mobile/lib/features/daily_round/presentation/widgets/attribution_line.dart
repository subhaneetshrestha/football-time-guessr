import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/open_external_url.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/attribution.dart';

/// The credit the image licence requires, shown under every photo. Once the
/// photo is [settled] the licence links to its source page, which carries the
/// full terms. Until then the credit is plain text: Commons file names often
/// name the match, so the link would give the answer away.
class AttributionLine extends StatefulWidget {
  const AttributionLine({
    super.key,
    required this.attribution,
    required this.settled,
    this.openUrl = openExternalUrl,
    this.onOpened,
  });

  final Attribution attribution;

  /// Whether the guess is over, so the source page may be opened.
  final bool settled;

  /// Opens the source page. Tests pass a fake.
  final UrlOpener openUrl;

  /// Called when the player taps the source link.
  final VoidCallback? onOpened;

  @override
  State<AttributionLine> createState() => _AttributionLineState();
}

class _AttributionLineState extends State<AttributionLine> {
  late final _licenceTap = TapGestureRecognizer()..onTap = _openSource;

  @override
  void dispose() {
    _licenceTap.dispose();
    super.dispose();
  }

  Future<void> _openSource() async {
    final url = widget.attribution.sourceUrl;
    if (url == null) return;
    widget.onOpened?.call();
    final opened = await widget.openUrl(url);
    if (opened || !mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(context.l10n.linkOpenFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final license = widget.attribution.license;
    final linked = widget.settled && widget.attribution.sourceUrl != null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: l10n.photoCredit(widget.attribution.artist)),
            if (linked)
              TextSpan(
                text: license,
                semanticsLabel: l10n.licenceLinkLabel(license),
                recognizer: _licenceTap,
                style: const TextStyle(decoration: TextDecoration.underline),
              )
            else
              TextSpan(text: license),
          ],
        ),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
