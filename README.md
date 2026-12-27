# JobConnect Cambodia

## Guest browsing and job sharing

Choose **Browse as guest** on the sign-in screen to search jobs and view their
details. Applying requires a job seeker account. From a job's detail screen,
use the share menu to open the device's sharing options or copy its link.

The Laravel server supplies the public job link. For links to work for other
people and social apps, set the backend's `APP_URL` to its publicly reachable
HTTPS origin and clear cached configuration (`php artisan config:clear`). A
localhost or emulator address only works on the corresponding local machine.

## Android debug build on this PC

Run `Build Android debug.cmd` in this folder. It uses the Java 21 JDK installed
under `%LOCALAPPDATA%\JobConnect\jdk21` for this build, without changing the
Flutter JDK setting for other projects. The APK is written to
`build\app\outputs\flutter-apk\app-debug.apk`.

On another computer, install a compatible JDK 21 and configure Flutter to use it,
or place it under `%LOCALAPPDATA%\JobConnect\jdk21` to use the script.

## Test a password reset on this PC

1. Start Laravel and run the Flutter app in **Live API** mode. If [the test inbox](http://127.0.0.1:8025/) is offline, double-click **Start JobConnect inbox.cmd** in this folder and leave its window open.
2. Choose **Forgot Password?**, enter an email already registered in this app and select **Send reset code**.
3. Choose **Open test inbox** in the debug app or open the link above on the PC running Laravel. Test emails stay on that PC. Check the recipient and copy the entire 64-character code from the newest JobConnect message.
4. Paste it into **Reset code**, enter a new password of at least eight characters twice and select **Reset password**. Sign in again with that password.

If the inbox is empty, check the email spelling and make sure the account is registered on this server. **Resend code** becomes available after one minute. Only the latest code works, once, for up to 60 minutes. If you close the inbox server, request a fresh code when it restarts.

### Setup on another Windows PC

Extract the Windows executable from the [Mailpit release](https://github.com/axllent/mailpit/releases/tag/v1.35.1) into `%LOCALAPPDATA%\JobConnect\Mailpit\`. In the Laravel project's local `.env`, use `APP_ENV=local` and `MAIL_MAILER=mailpit`. Run `php artisan config:clear` from the Laravel folder if configuration was cached. Use a real mail provider before deploying to users.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
