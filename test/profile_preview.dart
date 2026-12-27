import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/core/theme/app_theme.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/talent/talent_detail_screen.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

void main() {
  testWidgets('review profile layout', (tester) async {
    await tester.runAsync(() async {
      final sdk =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/';
      for (final entry in {
        'Roboto': [
          '${sdk}roboto-regular.ttf',
          '${sdk}roboto-medium.ttf',
          '${sdk}roboto-bold.ttf',
        ],
        'Khmer': [
          'C:/Windows/Fonts/KhmerUI.ttf',
          'C:/Windows/Fonts/KhmerUIb.ttf',
        ],
        'MaterialIcons': ['${sdk}materialicons-regular.otf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final f in entry.value) {
          loader.addFont(
            Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
          );
        }
        await loader.load();
      }
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => AppLocalizations.language.value = 'en');
    final theme = AppTheme.lightTheme;
    final previewTheme = theme.copyWith(
      textTheme: theme.textTheme.apply(
        fontFamily: 'Roboto',
        fontFamilyFallback: ['Khmer'],
      ),
      appBarTheme: theme.appBarTheme.copyWith(
        titleTextStyle: theme.appBarTheme.titleTextStyle!.copyWith(
          fontFamily: 'Roboto',
          fontFamilyFallback: ['Khmer'],
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: theme.filledButtonTheme.style!.copyWith(
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: 'Roboto', fontFamilyFallback: ['Khmer']),
          ),
        ),
      ),
    );
    for (final mode in ['viewer', 'compact', 'full', 'khmer', 'history']) {
      final full = mode != 'compact';
      final viewer = mode == 'viewer';
      AppLocalizations.language.value = mode == 'khmer' ? 'km' : 'en';
      final data = {
        'id': 91,
        'name': full ? 'Dara Sok' : 'Dara',
        'is_active': viewer || !full,
        'profile': {
          'headline': full ? 'App development' : 'Graphic Design',
          'location': 'Phnom Penh City',
          'gender': 'male',
          'age': 26,
          if (!viewer) 'availability': 'within_1_month',
          'employment_type': 'full_time',
          'experience_years': 5,
          if (viewer)
            'bio':
                'I build mobile apps with Flutter and have five years of experience working with product teams.',
          'expected_salary_min': 300,
          'expected_salary_max': 400,
          'education': 'Bachelor',
          'languages': ['English - Beginner', if (full) 'Khmer - Native'],
          if (full) 'skills': ['Flutter', 'Dart', 'UI design', 'Firebase'],
          if (full)
            'work_experience': [
              'Flutter developer at Mekong Studio (2024–Present)',
              'Mobile developer at Studio (2020–2024)',
            ],
        },
      };
      final state = AppState(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient(
            (req) async => http.Response.bytes(
              utf8.encode(jsonEncode({'data': data})),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
      );
      final key = GlobalKey();
      tester.view.physicalSize = const Size(394, 854);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: AppScope(
            state: state,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: previewTheme,
              initialRoute: '/profile',
              home: const SizedBox.shrink(),
              routes: {
                '/profile': (_) => MediaQuery(
                  data: const MediaQueryData(
                    size: Size(394, 854),
                    padding: EdgeInsets.only(top: 32, bottom: 38),
                  ),
                  child: const TalentDetailScreen(candidateId: 91),
                ),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (!full || mode == 'history') {
        await tester.tap(find.text('Work Experience').first);
        await tester.pumpAndSettle();
      }
      final render =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'build/talent-$mode.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }
  });
}
