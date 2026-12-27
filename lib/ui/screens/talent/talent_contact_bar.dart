import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/contact_links.dart';
import '../../../data/models/talent_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';
import '../account/personal_info_screen.dart';
import '../chats/chats_screen.dart';

class TalentContactBar extends StatelessWidget {
  const TalentContactBar({
    super.key,
    required this.candidate,
    required this.loading,
  });

  final TalentCandidateModel candidate;
  final bool loading;

  Future<void> _openContact(BuildContext context, Uri link) async {
    final phone = link.scheme == 'tel';
    var opened = false;
    try {
      opened = await launchUrl(
        link,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: phone ? '_self' : '_blank',
      );
    } on PlatformException {
      // The platform may not have a dialer or a browser.
    } on MissingPluginException {
      // Allow copying the contact on platforms without a launcher.
    }
    // A browser cannot confirm that a phone handler actually opened.
    if (!context.mounted || (opened && !(kIsWeb && phone))) return;
    final value = phone ? link.path : '@${link.pathSegments.single}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        action: SnackBarAction(
          label: tr('Copy'),
          onPressed: () => Clipboard.setData(ClipboardData(text: value)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final owner = AppScope.of(context).currentUser?.id == candidate.id;
    final phone = ContactLinks.phone(candidate.sharedPhone);
    final telegram = ContactLinks.telegram(candidate.sharedTelegram);

    void contact({Uri? link, String? request}) {
      if (owner) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                tr('This is your profile. Other members can contact you here.'),
              ),
              action: SnackBarAction(
                label: tr('Edit profile'),
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => const PersonalInfoScreen()),
                ),
              ),
            ),
          );
      } else if (link != null) {
        _openContact(context, link);
      } else {
        // A request is an editable draft. Only the member can send it.
        ChatsScreen.openConversation(
          context,
          candidate.toUserModel(),
          draft: request == null ? null : tr(request),
        );
      }
    }

    Widget shortcut(
      IconData icon,
      String label,
      String tooltip,
      VoidCallback action,
    ) {
      return Expanded(
        flex: 2,
        child: Tooltip(
          message: tr(tooltip),
          child: TextButton(
            onPressed: loading ? null : action,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 56),
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 25),
                const SizedBox(height: 3),
                Text(
                  tr(label),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 8, 16, 10),
        child: Row(
          children: [
            shortcut(
              Icons.telegram,
              'Telegram',
              telegram == null ? 'Request Telegram' : 'Open Telegram',
              () => contact(
                link: telegram,
                request:
                    'Hi! Could you share your Telegram username so we can discuss a job opportunity?',
              ),
            ),
            shortcut(
              Icons.call_outlined,
              'Call',
              phone == null ? 'Request a call' : 'Call',
              () => contact(
                link: phone,
                request:
                    'Hi! Could we discuss a job opportunity by phone? What number and time work for you?',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: FilledButton.icon(
                onPressed: () => contact(),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                label: Text(tr('Contact now'), textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
