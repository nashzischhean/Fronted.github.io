import 'package:flutter/material.dart';
import '../../../state/app_scope.dart';
import '../../../l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              tr('Appearance'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(tr('Choose how JobConnect looks on this device.')),
            const SizedBox(height: 18),
            Card(
              child: RadioGroup<ThemeMode>(
                groupValue: state.themeMode,
                onChanged: (value) {
                  if (value != null) state.setThemeMode(value);
                },
                child: Column(
                  children: [
                    for (final option in [
                      (
                        ThemeMode.system,
                        Icons.brightness_auto_outlined,
                        'System default',
                      ),
                      (ThemeMode.light, Icons.light_mode_outlined, 'Light'),
                      (ThemeMode.dark, Icons.dark_mode_outlined, 'Dark'),
                    ])
                      RadioListTile<ThemeMode>(
                        value: option.$1,
                        secondary: Icon(option.$2),
                        title: Text(tr(option.$3)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
