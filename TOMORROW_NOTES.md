# JobConnect work notes — 2026-12-12

## What was completed today

Added CV viewing from the **My Resume** sheet:

- PDF resumes open in an in-app viewer; DOC/DOCX files show a clear PDF-only preview message.
- Downloads use the existing authenticated Laravel route (`/resumes/{id}/download`) and Sanctum token.
- Added loading, download/render error, and retry states.
- Added the `pdfx` package and its PDF.js setup for Flutter Web.

Main files changed:

- `lib/ui/screens/account/account_screen.dart` — View action and navigation.
- `lib/ui/screens/account/resume_preview_screen.dart` — PDF preview UI.
- `lib/core/network/api_client.dart` — authenticated binary download.
- `lib/data/repositories/job_connect_repository.dart` and `lib/state/app_state.dart` — download flow.
- `pubspec.yaml` / `pubspec.lock` — PDF renderer dependency.
- `web/index.html` — PDF.js setup.
- `test/live_repository_test.dart` — authenticated download and API error tests.

## Verification

- `flutter analyze` on the changed Dart files: passed.
- `flutter test`: passed.
- `flutter build web --no-pub`: passed.
- `flutter build apk --debug --no-pub`: blocked because the installed JDK is 25.0.4 and the project's Kotlin compiler cannot parse that Java version (`JavaVersion.parse`).

## Next time

1. Configure a Java version supported by this project's Gradle/Kotlin setup, then retry the Android debug build.
2. Test previewing a real PDF with an authenticated account on the target device/browser.
3. If needed, decide whether DOC/DOCX should get an external-open/download flow or remain PDF-only.

## Project context

JobConnect is a Flutter app backed by a Laravel REST API and MySQL. Earlier work added the admin workspace, editable personal information, and profile-photo display; today's changes focused on CV preview.
