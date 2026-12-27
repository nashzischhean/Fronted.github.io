import 'json_parsers.dart';

/// Represents an authenticated or peer user from the `users` table.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final seekerProfile = json['seeker_profile'];
    final profileAvatarUrl = seekerProfile is Map
        ? seekerProfile['avatar_url']?.toString()
        : null;
    return UserModel(
      id: JsonParsers.parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'job_seeker').toString(),
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString() ?? profileAvatarUrl,
      isActive: json.containsKey('is_active')
          ? JsonParsers.parseBool(json['is_active'], fallback: true)
          : (json['status'] ?? 'active') == 'active',
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isActive: isActive,
    );
  }
}

/// Represents the `job_seeker_profiles` table.
class JobSeekerProfileModel {
  const JobSeekerProfileModel({
    required this.id,
    required this.userId,
    this.phone,
    this.headline,
    this.bio,
    this.dateOfBirth,
    this.gender,
    this.birthYear,
    this.location,
    this.education,
    this.telegram,
    this.sharePhone = false,
    this.shareTelegram = false,
    this.avatarUrl,
    this.preferredCategoryIds = const [],
    this.experienceYears = 0,
    this.skills = const [],
    this.workExperience = const [],
    this.certificates = const [],
    this.languages = const [],
    this.availability,
    this.employmentType,
    this.expectedSalary,
    this.expectedSalaryMin,
    this.expectedSalaryMax,
    this.portfolioUrl,
  });

  final int id;
  final int userId;
  final String? phone;
  final String? headline;
  final String? bio;
  final String? dateOfBirth;
  final String? gender;
  final int? birthYear;
  final String? location;
  final String? education;
  final String? telegram;
  final bool sharePhone;
  final bool shareTelegram;
  final String? avatarUrl;
  final List<int> preferredCategoryIds;
  final int experienceYears;
  final List<String> skills;
  final List<String> workExperience;
  final List<String> certificates;
  final List<String> languages;
  final String? availability;
  final String? employmentType;
  final int? expectedSalary;
  final int? expectedSalaryMin;
  final int? expectedSalaryMax;
  final String? portfolioUrl;

  factory JobSeekerProfileModel.fromJson(Map<String, dynamic> json) {
    return JobSeekerProfileModel(
      id: JsonParsers.parseInt(json['id']),
      userId: JsonParsers.parseInt(json['user_id']),
      phone: json['phone']?.toString(),
      headline: json['headline']?.toString(),
      bio: json['bio']?.toString(),
      dateOfBirth: json['date_of_birth']?.toString(),
      gender: json['gender']?.toString(),
      birthYear: JsonParsers.parseNullableInt(json['birth_year']),
      location: json['location']?.toString(),
      education: json['education']?.toString(),
      telegram: json['telegram']?.toString(),
      sharePhone: JsonParsers.parseBool(json['share_phone']),
      shareTelegram: JsonParsers.parseBool(json['share_telegram']),
      avatarUrl: json['avatar_url']?.toString(),
      preferredCategoryIds: json['preferred_categories'] is List
          ? (json['preferred_categories'] as List)
                .map(JsonParsers.parseInt)
                .where((id) => id > 0)
                .toList()
          : const [],
      experienceYears: JsonParsers.parseInt(json['experience_years']),
      skills: JsonParsers.parseStringList(json['skills']),
      workExperience: JsonParsers.parseStringList(json['work_experience']),
      certificates: JsonParsers.parseStringList(json['certificates']),
      languages: JsonParsers.parseStringList(json['languages']),
      availability: json['availability']?.toString(),
      employmentType: json['employment_type']?.toString(),
      expectedSalary: JsonParsers.parseNullableInt(json['expected_salary']),
      expectedSalaryMin: JsonParsers.parseNullableInt(
        json['expected_salary_min'] ?? json['expected_salary'],
      ),
      expectedSalaryMax: JsonParsers.parseNullableInt(
        json['expected_salary_max'] ?? json['expected_salary'],
      ),
      portfolioUrl: json['portfolio_url']?.toString(),
    );
  }

  Map<String, dynamic> toUpdatePayload({required String name, String? phone}) {
    return {
      'name': name,
      'phone': phone,
      'headline': headline,
      'bio': bio,
      'gender': gender,
      'birth_year': birthYear,
      'location': location,
      'telegram': telegram,
      'share_phone': sharePhone,
      'share_telegram': shareTelegram,
      'preferred_categories': preferredCategoryIds,
      'education': education,
      'experience_years': experienceYears,
      'skills': skills,
      'work_experience': workExperience,
      'certificates': certificates,
      'languages': languages,
      'availability': availability,
      'employment_type': employmentType,
      'expected_salary': expectedSalary,
      'expected_salary_min': expectedSalaryMin,
      'expected_salary_max': expectedSalaryMax,
    };
  }

  JobSeekerProfileModel copyWith({
    String? phone,
    String? headline,
    String? bio,
    String? dateOfBirth,
    String? gender,
    int? birthYear,
    String? location,
    String? education,
    String? telegram,
    bool? sharePhone,
    bool? shareTelegram,
    String? avatarUrl,
    List<int>? preferredCategoryIds,
    int? experienceYears,
    List<String>? skills,
    List<String>? workExperience,
    List<String>? certificates,
    List<String>? languages,
    String? availability,
    String? employmentType,
    int? expectedSalary,
    int? expectedSalaryMin,
    int? expectedSalaryMax,
    String? portfolioUrl,
  }) {
    return JobSeekerProfileModel(
      id: id,
      userId: userId,
      phone: phone ?? this.phone,
      headline: headline ?? this.headline,
      bio: bio ?? this.bio,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      birthYear: birthYear ?? this.birthYear,
      location: location ?? this.location,
      education: education ?? this.education,
      telegram: telegram ?? this.telegram,
      sharePhone: sharePhone ?? this.sharePhone,
      shareTelegram: shareTelegram ?? this.shareTelegram,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      preferredCategoryIds: preferredCategoryIds ?? this.preferredCategoryIds,
      experienceYears: experienceYears ?? this.experienceYears,
      skills: skills ?? this.skills,
      workExperience: workExperience ?? this.workExperience,
      certificates: certificates ?? this.certificates,
      languages: languages ?? this.languages,
      availability: availability ?? this.availability,
      employmentType: employmentType ?? this.employmentType,
      expectedSalary: expectedSalary ?? this.expectedSalary,
      expectedSalaryMin: expectedSalaryMin ?? this.expectedSalaryMin,
      expectedSalaryMax: expectedSalaryMax ?? this.expectedSalaryMax,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
    );
  }
}
