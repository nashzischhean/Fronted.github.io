import 'package:flutter/material.dart';

import '../../data/models/company_model.dart';

/// Selects an icon by category, regardless of the order returned by the API.
IconData categoryIcon(CategoryModel category) {
  final name = '${category.name} ${category.slug}'.toLowerCase();
  bool has(Iterable<String> terms) => terms.any(name.contains);

  if (has(['chef', 'cook', 'culinary', 'kitchen', 'restaurant', 'food'])) {
    return Icons.soup_kitchen_outlined;
  }
  if (has(['bank', 'finance', 'accounting', 'accountant'])) {
    return Icons.account_balance_outlined;
  }
  if (has([
    'information technology',
    'information-technology',
    'software',
    'computer',
    'developer',
  ])) {
    return Icons.computer_outlined;
  }
  if (has(['sales', 'marketing', 'advertising'])) {
    return Icons.campaign_outlined;
  }
  if (has(['ngo', 'nonprofit', 'non-profit', 'development'])) {
    return Icons.volunteer_activism_outlined;
  }
  if (has(['model', 'fashion'])) return Icons.checkroom_outlined;
  if (has(['waiter', 'waitress', 'waitstaff', 'serving'])) {
    return Icons.room_service_outlined;
  }
  if (has(['cafe', 'coffee', 'barista'])) return Icons.local_cafe_outlined;
  if (has(['hospitality', 'hotel', 'tourism', 'travel'])) {
    return Icons.hotel_outlined;
  }
  if (has(['engineering', 'construction', 'engineer'])) {
    return Icons.engineering_outlined;
  }
  if (has(['education', 'training', 'teacher', 'teaching'])) {
    return Icons.school_outlined;
  }
  if (has(['health', 'medical', 'nurse', 'doctor'])) {
    return Icons.local_hospital_outlined;
  }
  if (has(['customer service', 'customer-service', 'support'])) {
    return Icons.support_agent_outlined;
  }
  if (has(['administration', 'human resources', 'human-resources'])) {
    return Icons.badge_outlined;
  }
  if (has(['design', 'creative'])) return Icons.palette_outlined;

  return switch (category.icon?.trim().toLowerCase()) {
    'computer' || 'code' => Icons.computer_outlined,
    'account_balance' => Icons.account_balance_outlined,
    'campaign' => Icons.campaign_outlined,
    'hotel' => Icons.hotel_outlined,
    'engineering' => Icons.engineering_outlined,
    'school' => Icons.school_outlined,
    'local_hospital' => Icons.local_hospital_outlined,
    'badge' => Icons.badge_outlined,
    'volunteer_activism' => Icons.volunteer_activism_outlined,
    'support_agent' => Icons.support_agent_outlined,
    'palette' => Icons.palette_outlined,
    'restaurant' ||
    'restaurant_menu' ||
    'soup_kitchen' => Icons.soup_kitchen_outlined,
    _ => Icons.work_outline_rounded,
  };
}
