/// Only create dialer numbers and Telegram usernames, never arbitrary links
/// supplied by a profile.
abstract final class ContactLinks {
  static Uri? phone(String? value) {
    final digits = value?.replaceAll(RegExp(r'[\s().-]'), '') ?? '';
    if (!RegExp(r'^\+?[0-9]{6,15}$').hasMatch(digits)) return null;
    return Uri(scheme: 'tel', path: digits);
  }

  static Uri? telegram(String? value) {
    final username = RegExp(
      r'^(?:@|(?:https?://)?t\.me/)?([a-zA-Z][a-zA-Z0-9_]{3,31})/?$',
      caseSensitive: false,
    ).firstMatch(value?.trim() ?? '')?.group(1);
    return username == null ? null : Uri.https('t.me', '/$username');
  }
}
