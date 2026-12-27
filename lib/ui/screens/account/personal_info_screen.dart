import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/contact_links.dart';
import '../../../data/models/user_model.dart';
import '../../../state/app_scope.dart';
import '../../../state/app_state.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/profile_avatar_picker.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _headlineController = TextEditingController();
  final _bioController = TextEditingController();
  final _educationController = TextEditingController();
  final _experienceYearsController = TextEditingController();
  final _skillsController = TextEditingController();
  final _workExperienceController = TextEditingController();
  final _certificatesController = TextEditingController();
  final _languagesController = TextEditingController();
  final _phoneController = TextEditingController();
  final _telegramController = TextEditingController();
  final _expectedSalaryController = TextEditingController();
  final _selectedCategories = <int>{};
  bool _initialized = false;
  bool _isSaving = false;
  bool _isLoadingProfile = false;
  bool _sharePhone = false;
  bool _shareTelegram = false;
  String? _gender;
  String? _location;
  String? _availability;
  String? _employmentType;
  int? _birthYear;

  static const _availabilityOptions = {
    'immediately': 'Immediately',
    'within_2_weeks': 'Within two weeks',
    'within_1_month': 'Within one month',
    'to_discuss': 'To discuss',
  };

  static const _employmentTypeOptions = {
    'full_time': 'Full-time',
    'part_time': 'Part-time',
    'contract': 'Contract',
    'internship': 'Internship',
    'flexible': 'Flexible',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final state = AppScope.of(context);
    final user = state.currentUser;
    final profile = state.profile;
    if (user == null || profile == null) return;
    _nameController.text = user.name;
    _headlineController.text = profile.headline ?? '';
    _bioController.text = profile.bio ?? '';
    _educationController.text = profile.education ?? '';
    _experienceYearsController.text = profile.experienceYears.toString();
    _skillsController.text = profile.skills.join('\n');
    _workExperienceController.text = profile.workExperience.join('\n');
    _certificatesController.text = profile.certificates.join('\n');
    _languagesController.text = profile.languages.join('\n');
    _phoneController.text = profile.phone ?? user.phone ?? '';
    _telegramController.text = profile.telegram ?? '';
    _sharePhone = profile.sharePhone;
    _shareTelegram = profile.shareTelegram;
    final salaryMin = profile.expectedSalaryMin ?? profile.expectedSalary;
    final salaryMax = profile.expectedSalaryMax ?? profile.expectedSalary;
    _expectedSalaryController.text = salaryMin == null
        ? ''
        : salaryMax == null || salaryMax == salaryMin
        ? salaryMin.toString()
        : '$salaryMin - $salaryMax';
    _gender = profile.gender;
    _location = profile.location;
    _availability = profile.availability;
    _employmentType = profile.employmentType;
    _birthYear = profile.birthYear;
    _selectedCategories.addAll(profile.preferredCategoryIds);
    _initialized = true;
  }

  Future<void> _reloadProfile(AppState state) async {
    setState(() => _isLoadingProfile = true);
    try {
      await state.loadProfile();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } finally {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _bioController.dispose();
    _educationController.dispose();
    _experienceYearsController.dispose();
    _skillsController.dispose();
    _workExperienceController.dispose();
    _certificatesController.dispose();
    _languagesController.dispose();
    _phoneController.dispose();
    _telegramController.dispose();
    _expectedSalaryController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(AppState state) async {
    await pickAndUploadProfilePhoto(context, state);
  }

  Future<void> _save(AppState state, JobSeekerProfileModel profile) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final phone = _phoneController.text.trim();
    final telegram = _telegramController.text.trim();
    final expectedSalary = _parseExpectedSalaryRange(
      _expectedSalaryController.text,
    );
    final updatedProfile = JobSeekerProfileModel(
      id: profile.id,
      userId: profile.userId,
      phone: phone.isEmpty ? null : phone,
      headline: _optionalText(_headlineController.text),
      bio: _optionalText(_bioController.text),
      dateOfBirth: profile.dateOfBirth,
      gender: _gender,
      birthYear: _birthYear,
      location: _location,
      education: _optionalText(_educationController.text),
      telegram: telegram.isEmpty ? null : telegram,
      sharePhone: _sharePhone,
      shareTelegram: _shareTelegram,
      avatarUrl: profile.avatarUrl,
      preferredCategoryIds: _selectedCategories.toList()..sort(),
      experienceYears:
          int.tryParse(_experienceYearsController.text.trim()) ?? 0,
      skills: _parseLines(_skillsController.text),
      workExperience: _parseLines(_workExperienceController.text),
      certificates: _parseLines(_certificatesController.text),
      languages: _parseLines(_languagesController.text),
      availability: _availability,
      employmentType: _employmentType,
      expectedSalary: expectedSalary?.min == expectedSalary?.max
          ? expectedSalary?.min
          : null,
      expectedSalaryMin: expectedSalary?.min,
      expectedSalaryMax: expectedSalary?.max,
      portfolioUrl: profile.portfolioUrl,
    );

    try {
      await state.updateProfile(
        name: _nameController.text.trim(),
        phone: phone.isEmpty ? null : phone,
        updatedProfile: updatedProfile,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Personal information saved.'))),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Could not save personal information: $error')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _optionalText(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  List<String> _parseLines(String value) {
    final seen = <String>{};
    return value
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && seen.add(line.toLowerCase()))
        .toList();
  }

  String? _validateListField(
    String? value, {
    required int maxItems,
    required int maxLength,
  }) {
    final entries = _parseLines(value ?? '');
    if (entries.length > maxItems) {
      return tr('Enter no more than $maxItems entries.');
    }
    if (entries.any((entry) => entry.length > maxLength)) {
      return tr('Each entry must be $maxLength characters or fewer.');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.currentUser;
    final profile = state.profile;
    final city =
        _location != null && ApiConfig.cambodiaLocations.contains(_location)
        ? _location
        : null;

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: Text(tr('Personal info'))),
      body: profile == null
          ? _ProfileUnavailable(
              isLoading: state.isInitializing || _isLoadingProfile,
              onRetry: () => _reloadProfile(state),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const _SectionHeading('Basic info'),
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: state.isBusy
                                ? null
                                : () => _pickPhoto(state),
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      tr('Profile photo'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  ProfileAvatar(
                                    name: user?.name ?? '',
                                    imageUrl:
                                        user?.avatarUrl ?? profile.avatarUrl,
                                    radius: 28,
                                    backgroundColor: AppTheme.primary,
                                    foregroundColor: Colors.white,
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.chevron_right,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(height: 28),
                          TextFormField(
                            controller: _nameController,
                            maxLength: 255,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: tr('Name'),
                              prefixIcon: Icon(Icons.person_outline),
                              counterText: '',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return tr('Enter your name.');
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 16),
                          Text(
                            tr('Gender'),
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _genderChip('Male', 'male'),
                              _genderChip('Female', 'female'),
                              _genderChip(
                                'Prefer not to say',
                                'prefer_not_to_say',
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            initialValue: _birthYear,
                            decoration: InputDecoration(
                              labelText: tr('Birth year'),
                              prefixIcon: Icon(Icons.cake_outlined),
                            ),
                            hint: Text(tr('Select birth year')),
                            items: [
                              for (
                                var year = DateTime.now().year;
                                year >= 1900;
                                year--
                              )
                                DropdownMenuItem(
                                  value: year,
                                  child: Text('$year'),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _birthYear = value);
                            },
                          ),
                          SizedBox(height: 16),
                          Text(
                            tr('Preferred jobs'),
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 8),
                          if (state.categories.isEmpty)
                            Text(
                              tr('No job categories are available right now.'),
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (final category in state.categories)
                                  FilterChip(
                                    label: Text(category.name),
                                    selected: _selectedCategories.contains(
                                      category.id,
                                    ),
                                    onSelected: (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedCategories.add(category.id);
                                        } else {
                                          _selectedCategories.remove(
                                            category.id,
                                          );
                                        }
                                      });
                                    },
                                  ),
                              ],
                            ),
                          SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: city,
                            decoration: InputDecoration(
                              labelText: tr('Preferred city'),
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            hint: Text(tr('Select a city')),
                            items: [
                              for (final location
                                  in ApiConfig.cambodiaLocations)
                                DropdownMenuItem(
                                  value: location,
                                  child: Text(location),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _location = value);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  const _SectionHeading('Professional profile'),
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _headlineController,
                            maxLength: 255,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: tr('Professional headline'),
                              hintText: tr('Accountant, Mobile Developer, ...'),
                              prefixIcon: Icon(Icons.badge_outlined),
                              counterText: '',
                            ),
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _bioController,
                            maxLength: 2000,
                            maxLines: 4,
                            minLines: 3,
                            decoration: InputDecoration(
                              labelText: tr('Professional summary'),
                              alignLabelWithHint: true,
                              hintText: tr(
                                'Introduce your strengths and goals.',
                              ),
                            ),
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _educationController,
                            maxLength: 255,
                            decoration: InputDecoration(
                              labelText: tr('Education or qualification'),
                              prefixIcon: Icon(Icons.school_outlined),
                              counterText: '',
                            ),
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _experienceYearsController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: tr('Years of experience'),
                              prefixIcon: Icon(Icons.work_history_outlined),
                            ),
                            validator: (value) {
                              final years = int.tryParse(value?.trim() ?? '');
                              if (years == null || years < 0 || years > 60) {
                                return tr('Enter a number from 0 to 60.');
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _skillsController,
                            maxLines: 4,
                            minLines: 2,
                            decoration: InputDecoration(
                              labelText: tr('Skills'),
                              hintText: tr('Enter one skill per line'),
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.psychology_outlined),
                            ),
                            validator: (value) {
                              final skills = _parseLines(value ?? '');
                              if (skills.length > 30) {
                                return tr('Enter no more than 30 skills.');
                              }
                              if (skills.any((skill) => skill.length > 60)) {
                                return tr(
                                  'Each skill must be 60 characters or fewer.',
                                );
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _workExperienceController,
                            maxLines: 5,
                            minLines: 3,
                            decoration: InputDecoration(
                              labelText: tr('Work experience'),
                              hintText: tr(
                                'One role per line, for example: Accountant at ABC Co. (2021–2024)',
                              ),
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.business_center_outlined),
                            ),
                            validator: (value) {
                              final experience = _parseLines(value ?? '');
                              if (experience.length > 20) {
                                return tr(
                                  'Enter no more than 20 work experience entries.',
                                );
                              }
                              if (experience.any(
                                (entry) => entry.length > 500,
                              )) {
                                return tr(
                                  'Each entry must be 500 characters or fewer.',
                                );
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _availability,
                            decoration: InputDecoration(
                              labelText: tr('Availability'),
                              prefixIcon: Icon(Icons.event_available_outlined),
                            ),
                            hint: Text(tr('Select availability')),
                            items: [
                              for (final option in _availabilityOptions.entries)
                                DropdownMenuItem(
                                  value: option.key,
                                  child: Text(tr(option.value)),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _availability = value);
                            },
                          ),
                          SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _employmentType,
                            decoration: InputDecoration(
                              labelText: tr('Employment type'),
                              prefixIcon: Icon(Icons.schedule_outlined),
                            ),
                            hint: Text(tr('Select employment type')),
                            items: [
                              for (final option
                                  in _employmentTypeOptions.entries)
                                DropdownMenuItem(
                                  value: option.key,
                                  child: Text(tr(option.value)),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _employmentType = value);
                            },
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _certificatesController,
                            maxLines: 4,
                            minLines: 2,
                            decoration: InputDecoration(
                              labelText: tr('Certificates'),
                              hintText: tr('Enter one certificate per line'),
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.verified_outlined),
                            ),
                            validator: (value) => _validateListField(
                              value,
                              maxItems: 30,
                              maxLength: 150,
                            ),
                          ),
                          SizedBox(height: 16),
                          TextFormField(
                            controller: _languagesController,
                            maxLines: 4,
                            minLines: 2,
                            decoration: InputDecoration(
                              labelText: tr('Languages'),
                              hintText: tr(
                                'One language per line, for example: Khmer - Native',
                              ),
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.translate_rounded),
                            ),
                            validator: (value) => _validateListField(
                              value,
                              maxItems: 20,
                              maxLength: 100,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  const _SectionHeading('Contact info'),
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _phoneController,
                            onChanged: (_) {
                              if (_sharePhone) {
                                setState(() => _sharePhone = false);
                              }
                            },
                            maxLength: 30,
                            keyboardType: TextInputType.phone,
                            validator: (value) =>
                                _sharePhone && ContactLinks.phone(value) == null
                                ? tr('Enter a valid phone number to share.')
                                : null,
                            decoration: InputDecoration(
                              labelText: tr('Mobile number'),
                              hintText: tr('+855 12 345 678'),
                              prefixIcon: Icon(Icons.phone_outlined),
                              counterText: '',
                              errorMaxLines: 3,
                            ),
                          ),
                          _ContactSwitch(
                            title: 'Share phone number',
                            value: _sharePhone,
                            onChanged: (value) =>
                                setState(() => _sharePhone = value),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _telegramController,
                            onChanged: (_) {
                              if (_shareTelegram) {
                                setState(() => _shareTelegram = false);
                              }
                            },
                            maxLength: 255,
                            validator: (value) =>
                                _shareTelegram &&
                                    ContactLinks.telegram(value) == null
                                ? tr(
                                    'Enter a Telegram username or t.me link to share.',
                                  )
                                : null,
                            decoration: InputDecoration(
                              labelText: tr('Telegram'),
                              hintText: tr('@username'),
                              prefixIcon: Icon(Icons.telegram),
                              counterText: '',
                              errorMaxLines: 3,
                            ),
                          ),
                          _ContactSwitch(
                            title: 'Share Telegram',
                            value: _shareTelegram,
                            onChanged: (value) =>
                                setState(() => _shareTelegram = value),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _expectedSalaryController,
                            maxLength: 21,
                            keyboardType: TextInputType.numberWithOptions(
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: tr(
                                'Expected monthly salary range (USD)',
                              ),
                              hintText: tr('e.g. 600 - 700'),
                              prefixIcon: Icon(Icons.payments_outlined),
                              counterText: '',
                            ),
                            validator: (value) {
                              final salary = value?.trim() ?? '';
                              if (salary.isEmpty) return null;
                              if (_parseExpectedSalaryRange(salary) == null) {
                                return tr('Enter a valid salary range in USD.');
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: profile == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: FilledButton(
                  onPressed: _isSaving ? null : () => _save(state, profile),
                  child: _isSaving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(tr('Save')),
                ),
              ),
            ),
    );
  }

  Widget _genderChip(String label, String value) {
    return ChoiceChip(
      label: Text(tr(label)),
      selected: _gender == value,
      onSelected: (selected) {
        setState(() => _gender = selected ? value : null);
      },
    );
  }
}

class _ContactSwitch extends StatelessWidget {
  const _ContactSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        tr(title),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        tr(
          value
              ? 'Visible to all signed-in members on your talent profile.'
              : 'Private. Members can ask in chat.',
        ),
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _ExpectedSalaryRange {
  const _ExpectedSalaryRange(this.min, this.max);

  final int? min;
  final int? max;
}

_ExpectedSalaryRange? _parseExpectedSalaryRange(String input) {
  final value = input
      .trim()
      .replaceAll(',', '')
      .replaceAll('\$', '')
      .replaceAll('\u2013', '-')
      .replaceAll('\u2014', '-')
      .replaceAll('\u2212', '-');
  if (value.isEmpty) return const _ExpectedSalaryRange(null, null);
  final match = RegExp(
    r'^(\d{1,9})(?:\s*(?:-|to)\s*(\d{1,9}))?$',
    caseSensitive: false,
  ).firstMatch(value);
  if (match == null) return null;
  final min = int.tryParse(match.group(1)!);
  final max = int.tryParse(match.group(2) ?? match.group(1)!);
  if (min == null || max == null || max < min) return null;
  return _ExpectedSalaryRange(min, max);
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ProfileUnavailable extends StatelessWidget {
  const _ProfileUnavailable({required this.isLoading, required this.onRetry});

  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              CircularProgressIndicator()
            else ...[
              Text(
                tr('Personal information could not be loaded.'),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: Icon(Icons.refresh),
                label: Text(tr('Try again')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
