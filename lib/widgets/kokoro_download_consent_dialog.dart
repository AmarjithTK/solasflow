import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/palette.dart' show AppColorAccess;

class KokoroDownloadConsentDialog extends StatelessWidget {
  const KokoroDownloadConsentDialog({
    required this.onAccept,
    required this.onDecline,
    super.key,
  });

  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return AlertDialog(
      title: Text(AppLocalizations.of(context)!.kokoroDownloadTitle),
      content: Text(AppLocalizations.of(context)!.kokoroDownloadDescription),
      actions: [
        TextButton(
          onPressed: onDecline,
          style: TextButton.styleFrom(
            foregroundColor: c.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(AppLocalizations.of(context)!.kokoroKeepPiper),
        ),
        FilledButton.icon(
          onPressed: onAccept,
          style: FilledButton.styleFrom(
            backgroundColor: c.accent,
            foregroundColor: c.primaryActionOn,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          icon: const Icon(Icons.download_rounded),
          label: Text(AppLocalizations.of(context)!.kokoroAcceptAndDownload),
        ),
      ],
    );
  }
}
