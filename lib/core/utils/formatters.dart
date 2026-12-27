import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../../l10n/app_localizations.dart';

/// Formatting helpers for salaries, dates, file sizes, and status badges.
class Formatters {
  Formatters._();

  static String salaryRange({
    int? min,
    int? max,
    String? salaryType,
    String currency = 'USD',
    bool isNegotiable = false,
  }) {
    final symbol = currency == 'USD' ? '\$' : '$currency ';
    final type =
        salaryType ??
        (isNegotiable
            ? 'negotiable'
            : min == null && max == null
            ? null
            : min == max
            ? 'fixed'
            : 'range');

    switch (type) {
      case 'fixed':
        final amount = min ?? max;
        return amount == null ? 'Fixed salary' : 'Fixed: $symbol$amount / mo';
      case 'range':
        if (min != null && max != null) {
          if (min == max) return 'Fixed: $symbol$min / mo';
          return 'Range: $symbol$min - $symbol$max / mo';
        }
        if (min != null) return 'From $symbol$min / mo';
        if (max != null) return 'Up to $symbol$max / mo';
        return '';
      case 'negotiable':
        return 'Negotiable - Based on experience and qualifications';
      case 'competitive':
        return 'Competitive - Based on market rates';
      default:
        if (min != null && max != null) {
          return min == max
              ? '$symbol$min / mo'
              : '$symbol$min - $symbol$max / mo';
        }
        if (min != null) return 'From $symbol$min / mo';
        if (max != null) return 'Up to $symbol$max / mo';
        return '';
    }
  }

  static String jobType(String value) {
    return ApiConfig.jobTypeLabels[value] ?? value;
  }

  static String experienceLevel(String value) {
    return ApiConfig.experienceLevelLabels[value] ?? value;
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String relativeTime(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  static String shortDate(DateTime? date) {
    if (date == null) return 'No deadline';
    if (AppLocalizations.language.value == 'km') {
      const khmerMonths = [
        'មករា',
        'កុម្ភៈ',
        'មីនា',
        'មេសា',
        'ឧសភា',
        'មិថុនា',
        'កក្កដា',
        'សីហា',
        'កញ្ញា',
        'តុលា',
        'វិច្ឆិកា',
        'ធ្នូ',
      ];
      return '${date.day} ${khmerMonths[date.month - 1]} ${date.year}';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  static String applicationStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'reviewing':
        return 'Reviewing';
      case 'shortlisted':
        return 'Shortlisted';
      case 'interview':
        return 'Interview';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'withdrawn':
        return 'Withdrawn';
      default:
        return status;
    }
  }

  static Color applicationStatusColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFD97706);
      case 'reviewing':
        return const Color(0xFF2563EB);
      case 'shortlisted':
        return const Color(0xFF7C3AED);
      case 'interview':
        return const Color(0xFF0D9488);
      case 'accepted':
        return const Color(0xFF16A34A);
      case 'rejected':
        return const Color(0xFFDC2626);
      case 'withdrawn':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFF6B7280);
    }
  }
}
