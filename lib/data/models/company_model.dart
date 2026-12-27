import 'json_parsers.dart';

/// Represents a record from the `companies` table.
class CompanyModel {
  const CompanyModel({
    required this.id,
    required this.name,
    required this.slug,
    this.userId,
    this.logoUrl,
    this.industry,
    this.companySize,
    this.location,
    this.website,
    this.email,
    this.phone,
    this.description,
    this.isVerified = false,
  });

  final int id;
  final int? userId;
  final String name;
  final String slug;
  final String? logoUrl;
  final String? industry;
  final String? companySize;
  final String? location;
  final String? website;
  final String? email;
  final String? phone;
  final String? description;
  final bool isVerified;

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: JsonParsers.parseInt(json['id']),
      userId: JsonParsers.parseNullableInt(json['user_id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      logoUrl: json['logo_url']?.toString(),
      industry: json['industry']?.toString(),
      companySize: json['company_size']?.toString(),
      location: json['location']?.toString(),
      website: json['website']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      description: json['description']?.toString(),
      isVerified: JsonParsers.parseBool(json['is_verified']),
    );
  }
}

/// Represents a record from the `categories` table.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
    this.jobsCount = 0,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String slug;
  final String? icon;
  final int jobsCount;
  final bool isActive;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: JsonParsers.parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      icon: json['icon']?.toString(),
      jobsCount: JsonParsers.parseInt(json['jobs_count']),
      isActive: JsonParsers.parseBool(json['is_active'], fallback: true),
    );
  }
}
