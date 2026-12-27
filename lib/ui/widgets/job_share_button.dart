import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/job_model.dart';
import '../../l10n/app_localizations.dart';

/// Shares the public URL supplied by the server or copies it to the clipboard.
class JobShareButton extends StatelessWidget {
  const JobShareButton({super.key, required this.job, this.compact = false});

  final JobModel job;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final url = job.shareUrl?.trim();
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<String>(
      tooltip: tr('Share job'),
      icon: const Icon(Icons.share_outlined),
      style: compact
          ? IconButton.styleFrom(visualDensity: VisualDensity.compact)
          : null,
      onSelected: (action) async {
        try {
          if (action == 'copy') {
            await Clipboard.setData(ClipboardData(text: uri.toString()));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(tr('Job link copied'))));
            }
          } else {
            final box = context.findRenderObject() as RenderBox?;
            await SharePlus.instance.share(
              ShareParams(
                text: '${job.title}\n$uri',
                sharePositionOrigin: box == null
                    ? null
                    : box.localToGlobal(Offset.zero) & box.size,
              ),
            );
          }
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(tr('Could not share job. Please copy the link.')),
              ),
            );
          }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'share', child: Text(tr('Share job'))),
        PopupMenuItem(value: 'copy', child: Text(tr('Copy link'))),
      ],
    );
  }
}
