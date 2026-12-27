import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/jobs/home_jobs_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    DevicePreview(enabled: !kReleaseMode, builder: (context) => const MyApp()),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.initialize();
    _state.startMessageUpdates();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: ValueListenableBuilder<String>(
        valueListenable: AppLocalizations.language,
        builder: (context, languageCode, _) => ListenableBuilder(
          listenable: _state,
          builder: (context, _) => MaterialApp(
            // DevicePreview 1.x requires this flag; Flutter now ignores it.
            // ignore: deprecated_member_use
            useInheritedMediaQuery: true,
            locale: Locale(languageCode),
            supportedLocales: const [Locale('en'), Locale('km')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: DevicePreview.appBuilder,
            debugShowCheckedModeBanner: false,
            title: tr('JobConnect Cambodia'),
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: _state.themeMode,
            home: AnimatedBuilder(
              animation: _state,
              builder: (context, _) {
                if (_state.isInitializing) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!_state.isAuthenticated && !_state.isGuest) {
                  return const LoginScreen();
                }

                return const HomeJobsScreen();
              },
            ),
          ),
        ),
      ),
    );
  }
}
