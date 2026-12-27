import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_scope.dart';

/// Compact language toggle shown in the main navigation and auth screens.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key, this.iconOnly = false});

  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final targetCode = state.languageCode == 'en' ? 'km' : 'en';
    final targetLabel = targetCode == 'km' ? 'ខ្មែរ' : 'EN';
    return Tooltip(
      message: tr('Switch language'),
      child: iconOnly
          ? IconButton(
              onPressed: () => state.setLanguage(targetCode),
              icon: const Icon(Icons.translate_rounded),
              visualDensity: VisualDensity.compact,
            )
          : OutlinedButton.icon(
              onPressed: () => state.setLanguage(targetCode),
              icon: const Icon(Icons.translate_rounded, size: 17),
              label: Text(targetLabel),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
    );
  }
}
