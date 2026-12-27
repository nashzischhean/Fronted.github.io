import 'package:flutter/foundation.dart';

/// Central configuration for the job-search API and domain constants.
class ApiConfig {
  ApiConfig._();

  static const String appName = 'JobConnect Cambodia';

  /// Public Telegram channel URL, supplied at build time.
  static const String telegramChannelUrl = String.fromEnvironment(
    'TELEGRAM_CHANNEL_URL',
  );

  /// Default Laravel API base URL depending on runtime platform.
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static const Duration requestTimeout = Duration(seconds: 20);

  static const List<String> cambodiaLocations = [
    'Phnom Penh',
    'Banteay Meanchey',
    'Battambang',
    'Kampong Cham',
    'Kampong Chhnang',
    'Kampong Speu',
    'Kampong Thom',
    'Kampot',
    'Kandal',
    'Kep',
    'Koh Kong',
    'Kratie',
    'Mondulkiri',
    'Oddar Meanchey',
    'Pailin',
    'Preah Sihanouk',
    'Preah Vihear',
    'Prey Veng',
    'Pursat',
    'Ratanakiri',
    'Siem Reap',
    'Stung Treng',
    'Svay Rieng',
    'Takeo',
    'Tboung Khmum',
    'Remote',
  ];

  static const Map<String, String> jobTypeLabels = {
    'full_time': 'Full-time',
    'part_time': 'Part-time',
    'internship': 'Internship',
    'contract': 'Contract',
    'remote': 'Remote',
  };

  static const Map<String, String> experienceLevelLabels = {
    'entry': 'Entry Level',
    'junior': 'Junior',
    'mid': 'Mid Level',
    'senior': 'Senior',
  };

  static const List<String> applicationStatuses = [
    'pending',
    'reviewing',
    'shortlisted',
    'interview',
    'accepted',
    'rejected',
    'withdrawn',
  ];
}
