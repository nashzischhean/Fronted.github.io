import '../../core/utils/formatters.dart';
import 'json_parsers.dart';
import 'user_model.dart';

class TalentFilterQuery {
  const TalentFilterQuery({
    this.search = '',
    this.province,
    this.skill,
    this.salaryMin,
    this.salaryMax,
    this.experienceMin,
    this.experienceMax,
    this.recommended = true,
    this.page = 1,
  });

  final String search;
  final String? province;
  final String? skill;
  final int? salaryMin;
  final int? salaryMax;
  final int? experienceMin;
  final int? experienceMax;
  final bool recommended;
  final int page;

  Map<String, dynamic> toQuery() => {
    'search': search.trim(),
    'province': province,
    'skill': skill,
    'salary_min': salaryMin,
    'salary_max': salaryMax,
    'experience_min': experienceMin,
    'experience_max': experienceMax,
    'sort': recommended ? 'recommended' : 'recent',
    'page': page,
  };

  TalentFilterQuery copyWith({
    String? search,
    String? province,
    bool clearProvince = false,
    String? skill,
    bool clearSkill = false,
    int? salaryMin,
    bool clearSalaryMin = false,
    int? salaryMax,
    bool clearSalaryMax = false,
    int? experienceMin,
    bool clearExperienceMin = false,
    int? experienceMax,
    bool clearExperienceMax = false,
    bool? recommended,
    int? page,
  }) => TalentFilterQuery(
    search: search ?? this.search,
    province: clearProvince ? null : (province ?? this.province),
    skill: clearSkill ? null : (skill ?? this.skill),
    salaryMin: clearSalaryMin ? null : (salaryMin ?? this.salaryMin),
    salaryMax: clearSalaryMax ? null : (salaryMax ?? this.salaryMax),
    experienceMin: clearExperienceMin
        ? null
        : (experienceMin ?? this.experienceMin),
    experienceMax: clearExperienceMax
        ? null
        : (experienceMax ?? this.experienceMax),
    recommended: recommended ?? this.recommended,
    page: page ?? this.page,
  );

  bool get hasFilters =>
      search.trim().isNotEmpty ||
      province != null ||
      (skill?.isNotEmpty ?? false) ||
      salaryMin != null ||
      salaryMax != null ||
      experienceMin != null ||
      experienceMax != null;
}

class TalentCandidatePage {
  const TalentCandidatePage({
    required this.candidates,
    required this.currentPage,
    required this.lastPage,
  });

  final List<TalentCandidateModel> candidates;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;
}

class TalentCandidateModel {
  const TalentCandidateModel({
    required this.id,
    required this.name,
    required this.experienceYears,
    required this.skills,
    required this.isActive,
    this.headline,
    this.sharedPhone,
    this.sharedTelegram,
    this.bio,
    this.education,
    this.location,
    this.expectedSalary,
    this.expectedSalaryMin,
    this.expectedSalaryMax,
    this.workExperience = const [],
    this.certificates = const [],
    this.languages = const [],
    this.gender,
    this.age,
    this.availability,
    this.employmentType,
    this.avatarUrl,
    this.lastActiveAt,
    this.profileUpdatedAt,
    this.isSaved = false,
  });

  final int id;
  final String name;
  final String? headline;
  final String? sharedPhone;
  final String? sharedTelegram;
  final String? bio;
  final String? education;
  final String? location;
  final int experienceYears;
  final List<String> skills;
  final int? expectedSalary;
  final int? expectedSalaryMin;
  final int? expectedSalaryMax;
  final List<String> workExperience;
  final List<String> certificates;
  final List<String> languages;
  final String? gender;
  final int? age;
  final String? availability;
  final String? employmentType;
  final String? avatarUrl;
  final DateTime? lastActiveAt;
  final DateTime? profileUpdatedAt;
  final bool isActive;
  final bool isSaved;

  String get recentActivityLabel => isActive
      ? 'Active recently'
      : lastActiveAt == null
      ? 'Activity not available'
      : 'Last active ${Formatters.relativeTime(lastActiveAt)}';

  UserModel toUserModel() => UserModel(
    id: id,
    name: name,
    email: '',
    role: 'job_seeker',
    avatarUrl: avatarUrl,
    isActive: true,
  );

  TalentCandidateModel copyWith({bool? isSaved}) => TalentCandidateModel(
    id: id,
    name: name,
    headline: headline,
    sharedPhone: sharedPhone,
    sharedTelegram: sharedTelegram,
    bio: bio,
    education: education,
    location: location,
    experienceYears: experienceYears,
    skills: skills,
    workExperience: workExperience,
    certificates: certificates,
    languages: languages,
    gender: gender,
    age: age,
    availability: availability,
    employmentType: employmentType,
    expectedSalary: expectedSalary,
    expectedSalaryMin: expectedSalaryMin,
    expectedSalaryMax: expectedSalaryMax,
    avatarUrl: avatarUrl,
    lastActiveAt: lastActiveAt,
    profileUpdatedAt: profileUpdatedAt,
    isActive: isActive,
    isSaved: isSaved ?? this.isSaved,
  );

  factory TalentCandidateModel.fromJson(Map<String, dynamic> json) {
    final contact = json['contact'] is Map ? json['contact'] as Map : const {};
    final profile = json['profile'] is Map
        ? Map<String, dynamic>.from(json['profile'] as Map)
        : <String, dynamic>{};
    return TalentCandidateModel(
      id: JsonParsers.parseInt(json['id'] ?? json['user_id']),
      name: (json['name'] ?? '').toString(),
      headline: profile['headline']?.toString(),
      sharedPhone: contact['phone']?.toString(),
      sharedTelegram: contact['telegram']?.toString(),
      bio: profile['bio']?.toString(),
      education: profile['education']?.toString(),
      location: profile['location']?.toString(),
      experienceYears: JsonParsers.parseInt(profile['experience_years']),
      skills: JsonParsers.parseStringList(profile['skills']),
      workExperience: JsonParsers.parseStringList(profile['work_experience']),
      certificates: JsonParsers.parseStringList(profile['certificates']),
      languages: JsonParsers.parseStringList(profile['languages']),
      gender: profile['gender']?.toString(),
      age: JsonParsers.parseNullableInt(profile['age']),
      availability: profile['availability']?.toString(),
      employmentType: profile['employment_type']?.toString(),
      expectedSalary: JsonParsers.parseNullableInt(profile['expected_salary']),
      expectedSalaryMin: JsonParsers.parseNullableInt(
        profile['expected_salary_min'] ?? profile['expected_salary'],
      ),
      expectedSalaryMax: JsonParsers.parseNullableInt(
        profile['expected_salary_max'] ?? profile['expected_salary'],
      ),
      avatarUrl: (json['avatar_url'] ?? profile['avatar_url'])?.toString(),
      lastActiveAt: JsonParsers.parseDate(json['last_active_at']),
      profileUpdatedAt: JsonParsers.parseDate(profile['updated_at']),
      isActive: JsonParsers.parseBool(json['is_active']),
      isSaved: JsonParsers.parseBool(json['is_saved']),
    );
  }
}
