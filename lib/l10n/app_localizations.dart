import 'package:flutter/foundation.dart';

/// Small, source-keyed catalogue for strings owned by the application.
/// Dynamic job, company, and candidate content stays in the language supplied
/// by its author or the server. Known notification templates are localized,
/// while names and other inserted content stay unchanged.
class AppLocalizations {
  AppLocalizations._();

  static final ValueNotifier<String> language = ValueNotifier<String>('en');

  static const Map<String, String> _km = {
    'English': 'ភាសាអង់គ្លេស',
    'Candidate saved.': 'បានរក្សាទុកបេក្ខជន។',
    'Candidate removed from saved.': 'បានដកបេក្ខជនចេញពីបញ្ជីរក្សាទុក។',
    'Loading…': 'កំពុងផ្ទុក…',
    'Load more candidates': 'ផ្ទុកបេក្ខជនបន្ថែម',
    'Remove saved candidate': 'ដកបេក្ខជនចេញពីបញ្ជីរក្សាទុក',
    'Save candidate': 'រក្សាទុកបេក្ខជន',
    'Job application': 'ពាក្យសុំការងារ',
    'Add status': 'បន្ថែមស្ថានភាព',
    'Enter a job title.': 'បញ្ចូលចំណងជើងការងារ។',
    'Choose a category.': 'ជ្រើសរើសប្រភេទ។',
    'Add a job description.': 'បញ្ចូលសេចក្តីពិពណ៌នាការងារ។',
    'Community and updates': 'សហគមន៍ និងព័ត៌មានថ្មីៗ',
    'Telegram Channel': 'ឆានែល Telegram',
    'Telegram channel': 'ឆានែល Telegram',
    'Telegram channel is not configured yet.':
        'មិនទាន់បានកំណត់ឆានែល Telegram នៅឡើយទេ។',
    'Could not open the Telegram channel.': 'មិនអាចបើកឆានែល Telegram បានទេ។',
    'Feedback': 'មតិយោបល់',
    'Overview': 'ទិដ្ឋភាពទូទៅ',
    'Dashboard': 'ផ្ទាំងគ្រប់គ្រង',
    'Job posts': 'ប្រកាសការងារ',
    'Job seekers': 'អ្នកស្វែងរកការងារ',
    'Employers': 'និយោជក',
    'Companies': 'ក្រុមហ៊ុន',
    'Job categories': 'ប្រភេទការងារ',
    'Reported jobs': 'ការងារដែលបានរាយការណ៍',
    'Reports & statistics': 'របាយការណ៍ និងស្ថិតិ',
    'Find jobs': 'ស្វែងរកការងារ',
    'Saved jobs': 'ការងារដែលបានរក្សាទុក',
    'Employer account': 'គណនីនិយោជក',
    'Khmer': 'ភាសាខ្មែរ',
    'Backend Connection': 'ការតភ្ជាប់ម៉ាស៊ីនមេ',
    'Offline Demo Mode': 'របៀបសាកល្បងក្រៅបណ្តាញ',
    'Preview all screens with sample Cambodia job data without running Laravel.':
        'មើលគ្រប់ទំព័រជាមួយទិន្នន័យការងារគំរូនៅកម្ពុជាដោយមិនចាំបាច់ដំណើរការ Laravel។',
    'Laravel API Base URL': 'URL មូលដ្ឋាន Laravel API',
    'Android Emulator: http://10.0.2.2:8000/api/v1':
        'កម្មវិធីត្រាប់តាម Android៖ http://10.0.2.2:8000/api/v1',
    'Profile photo updated.': 'បានធ្វើបច្ចុប្បន្នភាពរូបថតប្រវត្តិរូប។',
    'Could not update profile photo:':
        'មិនអាចធ្វើបច្ចុប្បន្នភាពរូបថតប្រវត្តិរូបបានទេ៖',
    'Profile photos must be 2 MB or smaller.':
        'រូបថតប្រវត្តិរូបត្រូវមានទំហំមិនលើសពី ២ មេកាបៃ។',
    'Language': 'ភាសា',
    'Switch language': 'ប្តូរភាសា',
    'JobConnect Cambodia': 'JobConnect កម្ពុជា',
    'Jobs': 'ការងារ',
    'Job': 'ការងារ',
    'Talent': 'បេក្ខជន',
    'Chats': 'ការជជែក',
    'Account': 'គណនី',
    'Admin': 'អ្នកគ្រប់គ្រង',
    'My jobs': 'ការងាររបស់ខ្ញុំ',
    'My job posts': 'ប្រកាសការងាររបស់ខ្ញុំ',
    'Notifications': 'ការជូនដំណឹង',
    'Search jobs': 'ស្វែងរកការងារ',
    'Search': 'ស្វែងរក',
    'Clear search': 'លុបការស្វែងរក',
    'Filter Jobs': 'ត្រងការងារ',
    'Filter jobs': 'ត្រងការងារ',
    'Reset': 'កំណត់ឡើងវិញ',
    'Province / City': 'ខេត្ត / ក្រុង',
    'All Cambodia': 'ទូទាំងប្រទេសកម្ពុជា',
    'Job Type': 'ប្រភេទការងារ',
    'Experience Level': 'កម្រិតបទពិសោធន៍',
    'Minimum Salary (USD / month)': 'ប្រាក់ខែអប្បបរមា (ដុល្លារ / ខែ)',
    'Maximum Salary (USD / month)': 'ប្រាក់ខែអតិបរមា (ដុល្លារ / ខែ)',
    'Min salary (USD)': 'ប្រាក់ខែអប្បបរមា (USD)',
    'Max salary (USD)': 'ប្រាក់ខែអតិបរមា (USD)',
    'e.g. 1000': 'ឧ. 1000',
    'e.g. 500': 'ឧ. 500',
    'Apply Filters': 'អនុវត្តតម្រង',
    'Post Job': 'ប្រកាសការងារ',
    'All jobs': 'ការងារទាំងអស់',
    'Area': 'តំបន់',
    'Full-time': 'ពេញម៉ោង',
    'Part-time': 'ក្រៅម៉ោង',
    'Internship': 'កម្មសិក្សា',
    'Contract': 'កិច្ចសន្យា',
    'Remote': 'ពីចម្ងាយ',
    'Entry Level': 'កម្រិតដំបូង',
    'Junior': 'កម្រិតដំបូង',
    'Mid Level': 'កម្រិតមធ្យម',
    'Senior': 'កម្រិតខ្ពស់',
    'Could not load jobs:': 'មិនអាចផ្ទុកការងារបានទេ៖',
    'Could not update saved jobs:':
        'មិនអាចធ្វើបច្ចុប្បន្នភាពការងារដែលបានរក្សាទុកបានទេ៖',
    'Sign In': 'ចូលគណនី',
    'Sign in failed:': 'ការចូលគណនីបរាជ័យ៖',
    'Email Address': 'អាសយដ្ឋានអ៊ីមែល',
    'Password': 'ពាក្យសម្ងាត់',
    'Show password': 'បង្ហាញពាក្យសម្ងាត់',
    'Hide password': 'លាក់ពាក្យសម្ងាត់',
    'Forgot Password?': 'ភ្លេចពាក្យសម្ងាត់?',
    'Switch to Live API to reset your password.':
        'សូមប្តូរទៅ Live API ដើម្បីកំណត់ពាក្យសម្ងាត់ឡើងវិញ។',
    'Reset password': 'កំណត់ពាក្យសម្ងាត់ឡើងវិញ',
    'Enter the email you use to sign in. We’ll send a single-use reset code.':
        'បញ្ចូលអ៊ីមែលដែលអ្នកប្រើដើម្បីចូល។ យើងនឹងផ្ញើលេខកូដសម្រាប់ប្រើតែម្តង។',
    'Open the test inbox on your computer. If this address is registered, copy the 64-character code from the newest JobConnect email.':
        'សូមបើកប្រអប់សំបុត្រសាកល្បងនៅលើកុំព្យូទ័ររបស់អ្នក។ បើអាសយដ្ឋាននេះបានចុះឈ្មោះ សូមចម្លងកូដ ៦៤ តួពីអ៊ីមែលចុងក្រោយរបស់ JobConnect។',
    'If this address is registered, copy the 64-character code from the newest JobConnect email. It expires in 60 minutes.':
        'បើអាសយដ្ឋាននេះបានចុះឈ្មោះ សូមចម្លងកូដ ៦៤ តួពីអ៊ីមែលចុងក្រោយរបស់ JobConnect។ កូដនេះនឹងផុតកំណត់ក្នុងរយៈពេល ៦០ នាទី។',
    'Open test inbox': 'បើកប្រអប់សំបុត្រសាកល្បង',
    'Double-click "Start JobConnect inbox.cmd" on your PC, then try again.':
        'សូមចុចពីរដងលើ “Start JobConnect inbox.cmd” នៅលើកុំព្យូទ័ររបស់អ្នក រួចព្យាយាមម្តងទៀត។',
    'Change email': 'ប្តូរអ៊ីមែល',
    'Send reset code': 'ផ្ញើលេខកូដ',
    'I already have a code': 'ខ្ញុំមានលេខកូដរួចហើយ',
    'Reset code': 'លេខកូដកំណត់ពាក្យសម្ងាត់ឡើងវិញ',
    'Paste the full 64-character code from the email.':
        'សូមបិទភ្ជាប់កូដទាំង ៦៤ តួពីអ៊ីមែល។',
    'New password': 'ពាក្យសម្ងាត់ថ្មី',
    'Password must be at least 8 characters':
        'ពាក្យសម្ងាត់ត្រូវមានយ៉ាងតិច ៨ តួអក្សរ',
    'Resend code': 'ផ្ញើលេខកូដម្តងទៀត',
    'You can resend the code in a minute.':
        'អ្នកអាចផ្ញើលេខកូដម្តងទៀតក្នុងមួយនាទី។',
    'The reset code is invalid or expired.':
        'លេខកូដមិនត្រឹមត្រូវ ឬបានផុតកំណត់។',
    'Password updated. Sign in with your new password.':
        'បានប្តូរពាក្យសម្ងាត់។ សូមចូលដោយប្រើពាក្យសម្ងាត់ថ្មី។',
    'Applicants': 'អ្នកដាក់ពាក្យ',
    'All job posts': 'ប្រកាសការងារទាំងអស់',
    'No applicants yet.': 'មិនទាន់មានអ្នកដាក់ពាក្យទេ។',
    'Load more applicants': 'ផ្ទុកអ្នកដាក់ពាក្យបន្ថែម',
    'Could not load applicants.': 'មិនអាចផ្ទុកបញ្ជីអ្នកដាក់ពាក្យបានទេ។',
    'Application details': 'ព័ត៌មានលម្អិតនៃពាក្យសុំការងារ',
    'Phone': 'លេខទូរស័ព្ទ',
    'Cover letter': 'លិខិតណែនាំ',
    'Employer notes': 'កំណត់ចំណាំរបស់និយោជក',
    'Could not download resume.': 'មិនអាចទាញយកប្រវត្តិរូបបានទេ។',
    'Scheduled': 'បានកំណត់ពេល',
    'Expired': 'ផុតកំណត់',
    'Apply by': 'ឈប់ទទួលពាក្យនៅ',
    'Posting date': 'ថ្ងៃប្រកាស',
    'Expiration date': 'ថ្ងៃផុតកំណត់',
    'Choose an expiration date.': 'សូមជ្រើសរើសថ្ងៃផុតកំណត់។',
    'Choose an expiration date on or after the posting date.':
        'សូមជ្រើសរើសថ្ងៃផុតកំណត់នៅថ្ងៃប្រកាស ឬក្រោយថ្ងៃប្រកាស។',
    'Applications close at the end of the expiration date in Cambodia.':
        'ការទទួលពាក្យបញ្ចប់នៅចុងថ្ងៃផុតកំណត់ តាមម៉ោងនៅកម្ពុជា។',
    'Confirm Password': 'បញ្ជាក់ពាក្យសម្ងាត់',
    'Create Account': 'បង្កើតគណនី',
    'Register': 'ចុះឈ្មោះ',
    'Job seeker': 'អ្នកស្វែងរកការងារ',
    'Job Seeker': 'អ្នកស្វែងរកការងារ',
    'Employer': 'និយោជក',
    'Account type': 'ប្រភេទគណនី',
    'Company name': 'ឈ្មោះក្រុមហ៊ុន',
    'Full Name': 'ឈ្មោះពេញ',
    'Phone Number (Optional)': 'លេខទូរស័ព្ទ (ស្រេចចិត្ត)',
    'Discover verified career opportunities across Cambodia.':
        'ស្វែងរកឱកាសការងារដែលបានផ្ទៀងផ្ទាត់នៅទូទាំងប្រទេសកម្ពុជា។',
    'Welcome back': 'សូមស្វាគមន៍មកវិញ',
    'Sign in to continue your career journey.':
        'ចូលគណនីដើម្បីបន្តដំណើរអាជីពរបស់អ្នក។',
    'This workspace is available to authenticated administrator accounts.':
        'កន្លែងធ្វើការនេះអាចប្រើបានសម្រាប់គណនីអ្នកគ្រប់គ្រងដែលបានចូលគណនីប៉ុណ្ណោះ។',
    'Permissions are enforced by the Laravel API. Administrator roles cannot be granted or changed from this screen.':
        'សិទ្ធិត្រូវបានគ្រប់គ្រងដោយ Laravel API។ តួនាទីអ្នកគ្រប់គ្រងមិនអាចផ្តល់ ឬផ្លាស់ប្តូរពីអេក្រង់នេះបានទេ។',
    'Create a job post to start receiving applications.':
        'បង្កើតប្រកាសការងារដើម្បីចាប់ផ្តើមទទួលពាក្យសុំ។',
    'Job seeker accounts can save and apply for this position.':
        'គណនីអ្នកស្វែងរកការងារអាចរក្សាទុក និងដាក់ពាក្យសម្រាប់មុខតំណែងនេះបាន។',
    'In-app preview currently supports PDF resumes. Upload a PDF to view it here.':
        'ការមើលប្រវត្តិរូបក្នុងកម្មវិធីគាំទ្រតែឯកសារ PDF ប៉ុណ្ណោះ។ សូមផ្ទុកឯកសារ PDF ដើម្បីមើលវានៅទីនេះ។',
    'Introduce your strengths and goals.':
        'សូមណែនាំអំពីចំណុចខ្លាំង និងគោលដៅរបស់អ្នក។',
    'One role per line, for example: Accountant at ABC Co. (2021–2024)':
        'មុខតំណែងមួយក្នុងមួយបន្ទាត់ ឧទាហរណ៍៖ គណនេយ្យករនៅក្រុមហ៊ុន ABC (2021–2024)',
    "Don't have an account?": 'មិនទាន់មានគណនីមែនទេ?',
    'Quick Sign In (Demo Seeker)': 'ចូលរហ័ស (គណនីសាកល្បង)',
    'Demo Mode': 'របៀបសាកល្បង',
    'Live API': 'API ផ្ទាល់',
    'Create Employer Account': 'បង្កើតគណនីនិយោជក',
    'Create Job Seeker Account': 'បង្កើតគណនីអ្នកស្វែងរកការងារ',
    'Reach qualified candidates across Cambodia':
        'ស្វែងរកបេក្ខជនមានសមត្ថភាពនៅទូទាំងប្រទេសកម្ពុជា',
    'Start your career search in Cambodia': 'ចាប់ផ្តើមស្វែងរកការងារនៅកម្ពុជា',
    'Employer accounts require Live API mode.':
        'គណនីនិយោជកត្រូវការរបៀប API ផ្ទាល់។',
    'Personal info': 'ព័ត៌មានផ្ទាល់ខ្លួន',
    'Save': 'រក្សាទុក',
    'Cancel': 'បោះបង់',
    'View': 'មើល',
    'Applied': 'បានដាក់ពាក្យ',
    'Saved': 'បានរក្សាទុក',
    'My resume': 'ប្រវត្តិរូបរបស់ខ្ញុំ',
    'No resumes uploaded yet.': 'មិនទាន់មានប្រវត្តិរូបត្រូវបានផ្ទុកឡើងទេ។',
    'Default resume': 'ប្រវត្តិរូបលំនាំដើម',
    'View resume': 'មើលប្រវត្តិរូប',
    'Set as default': 'កំណត់ជាលំនាំដើម',
    'Delete resume': 'លុបប្រវត្តិរូប',
    'Upload resume': 'ផ្ទុកប្រវត្តិរូបឡើង',
    'Enter a name for this resume.': 'បញ្ចូលឈ្មោះសម្រាប់ប្រវត្តិរូបនេះ។',
    'Talent directory': 'បញ្ជីបេក្ខជន',
    'Saved candidates': 'បេក្ខជនដែលបានរក្សាទុក',
    'Candidate profile': 'ប្រវត្តិរូបបេក្ខជន',
    'Could not load this candidate profile.':
        'មិនអាចផ្ទុកប្រវត្តិរូបបេក្ខជននេះបានទេ។',
    'Please try again.': 'សូមព្យាយាមម្តងទៀត។',
    'Expected salary': 'ប្រាក់ខែរំពឹងទុក',
    'Age': 'អាយុ',
    'Search names, skills, experience': 'ស្វែងរកឈ្មោះ ជំនាញ និងបទពិសោធន៍',
    'Recommended': 'ណែនាំ',
    'Recent': 'ថ្មីៗ',
    'Filter candidates': 'ត្រងបេក្ខជន',
    'Clear filters': 'សម្អាតតម្រង',
    'Try again': 'ព្យាយាមម្តងទៀត',
    'No candidates match these filters.': 'គ្មានបេក្ខជនត្រូវនឹងតម្រងទាំងនេះទេ។',
    'Saved candidates will appear here.':
        'បេក្ខជនដែលបានរក្សាទុកនឹងបង្ហាញនៅទីនេះ។',
    'Profile': 'ប្រវត្តិរូប',
    'Contact candidate': 'ទាក់ទងបេក្ខជន',
    'Start Chat': 'ចាប់ផ្តើមជជែក',
    'Could not start chat.': 'មិនអាចចាប់ផ្តើមការជជែកបានទេ។',
    'Professional summary': 'សេចក្តីសង្ខេបវិជ្ជាជីវៈ',
    'Experience and education': 'បទពិសោធន៍ និងការអប់រំ',
    'Work experience': 'បទពិសោធន៍ការងារ',
    'Personal Info': 'ព័ត៌មានផ្ទាល់ខ្លួន',
    'Education & Skill': 'ការអប់រំ និងជំនាញ',
    'Work Experience': 'បទពិសោធន៍ការងារ',
    'Self evaluation': 'ការវាយតម្លៃខ្លួនឯង',
    'Availability': 'ពេលវេលាអាចចាប់ផ្តើមការងារ',
    'Employment type': 'ប្រភេទការងារ',
    'Experience': 'បទពិសោធន៍',
    'Online': 'អនឡាញ',
    'Available': 'អាចចាប់ផ្តើម',
    'Contact now': 'ទាក់ទងឥឡូវនេះ',
    'Call': 'ហៅទូរស័ព្ទ',
    'Copy': 'ចម្លង',
    'Open Telegram': 'បើក Telegram',
    'This is your profile. Other members can contact you here.':
        'នេះជាប្រវត្តិរូបរបស់អ្នក។ សមាជិកផ្សេងទៀតអាចទាក់ទងអ្នកនៅទីនេះ។',
    'Request Telegram': 'ស្នើសុំ Telegram',
    'Request a call': 'ស្នើសុំការហៅទូរស័ព្ទ',
    'Hi! Could you share your Telegram username so we can discuss a job opportunity?':
        'សួស្តី! តើអ្នកអាចផ្ដល់ឈ្មោះគណនី Telegram ដើម្បីយើងពិភាក្សាអំពីឱកាសការងារបានទេ?',
    'Hi! Could we discuss a job opportunity by phone? What number and time work for you?':
        'សួស្តី! តើយើងអាចពិភាក្សាអំពីឱកាសការងារតាមទូរស័ព្ទបានទេ? សូមប្រាប់លេខទូរស័ព្ទ និងពេលវេលាដែលអ្នកងាយស្រួល។',
    'Available immediately': 'អាចចាប់ផ្តើមភ្លាមៗ',
    'Available within two weeks': 'អាចចាប់ផ្តើមក្នុងរយៈពេលពីរសប្តាហ៍',
    'Available within a month': 'អាចចាប់ផ្តើមក្នុងរយៈពេលមួយខែ',
    'Availability to discuss': 'ពេលចាប់ផ្តើមអាចពិភាក្សាបាន',
    'From': 'ចាប់ពី',
    'Up to': 'រហូតដល់',
    'month': 'ខែ',
    'year': 'ឆ្នាំ',
    'years': 'ឆ្នាំ',
    'More options': 'ជម្រើសបន្ថែម',
    'Copy profile ID': 'ចម្លងលេខសម្គាល់ប្រវត្តិរូប',
    'Candidate ID copied.': 'បានចម្លងលេខសម្គាល់បេក្ខជន។',
    'Level not specified': 'មិនបានបញ្ជាក់កម្រិត',
    'Beginner': 'កម្រិតដំបូង',
    'Elementary': 'កម្រិតមូលដ្ឋាន',
    'Intermediate': 'កម្រិតមធ្យម',
    'Upper intermediate': 'កម្រិតមធ្យមខ្ពស់',
    'Advanced': 'កម្រិតខ្ពស់',
    'Fluent': 'ស្ទាត់ជំនាញ',
    'Native': 'ភាសាកំណើត',
    'No work experience yet': 'មិនទាន់មានបទពិសោធន៍ការងារនៅឡើយ។',
    'Back': 'ត្រឡប់ក្រោយ',
    'Education': 'ការអប់រំ',
    'Required skills': 'ជំនាញដែលមាន',
    'Certificates': 'វិញ្ញាបនបត្រ',
    'Languages': 'ភាសា',
    'Not provided': 'មិនបានបញ្ជាក់',
    'yrs': 'ឆ្នាំ',
    'Immediately': 'ភ្លាមៗ',
    'Within two weeks': 'ក្នុងរយៈពេលពីរសប្តាហ៍',
    'Within one month': 'ក្នុងរយៈពេលមួយខែ',
    'To discuss': 'ពិភាក្សាបន្ថែម',
    'Flexible': 'អាចបត់បែនបាន',
    'Female': 'ស្រី',
    'Male': 'ប្រុស',
    'Other': 'ផ្សេងទៀត',
    'This candidate has not added a summary yet.':
        'បេក្ខជនមិនទាន់បានបន្ថែមសេចក្តីសង្ខេបនៅឡើយទេ។',
    'Education and skills have not been added yet.':
        'មិនទាន់មានព័ត៌មានអំពីការអប់រំ និងជំនាញនៅឡើយទេ។',
    'Select availability': 'ជ្រើសរើសពេលវេលាអាចចាប់ផ្តើម',
    'Select employment type': 'ជ្រើសរើសប្រភេទការងារ',
    'Enter one certificate per line': 'បញ្ចូលវិញ្ញាបនបត្រមួយក្នុងមួយបន្ទាត់',
    'One language per line, for example: Khmer - Native':
        'បញ្ចូលភាសាមួយក្នុងមួយបន្ទាត់ ឧទាហរណ៍៖ Khmer - Native',
    'Skills': 'ជំនាញ',
    'Job detail': 'ព័ត៌មានលម្អិតការងារ',
    'Company': 'ក្រុមហ៊ុន',
    'Apply now': 'ដាក់ពាក្យឥឡូវនេះ',
    'Mark all as read': 'សម្គាល់ទាំងអស់ថាបានអាន',
    'No notifications yet.': 'មិនទាន់មានការជូនដំណឹងទេ។',
    'Connection settings': 'ការកំណត់ការតភ្ជាប់',
    'Sign out': 'ចាកចេញ',
    'Logout': 'ចាកចេញ',
    'Settings': 'ការកំណត់',
    'Edit profile': 'កែសម្រួលប្រវត្តិរូប',
    'Resume': 'ប្រវត្តិរូបសង្ខេប',
    'My applications': 'ពាក្យសុំការងាររបស់ខ្ញុំ',
    'Mobile number': 'លេខទូរស័ព្ទ',
    'Telegram': 'Telegram',
    'Contact info': 'ព័ត៌មានទំនាក់ទំនង',
    'Share phone number': 'ចែករំលែកលេខទូរស័ព្ទ',
    'Share Telegram': 'ចែករំលែក Telegram',
    'Visible to all signed-in members on your talent profile.':
        'សមាជិកទាំងអស់ដែលបានចូលគណនីអាចមើលឃើញនៅលើប្រវត្តិរូបបេក្ខជនរបស់អ្នក។',
    'Private. Members can ask in chat.': 'ឯកជន។ សមាជិកអាចស្នើសុំតាមការជជែក។',
    'Enter a valid phone number to share.':
        'សូមបញ្ចូលលេខទូរស័ព្ទត្រឹមត្រូវដើម្បីចែករំលែក។',
    'Enter a Telegram username or t.me link to share.':
        'សូមបញ្ចូលឈ្មោះអ្នកប្រើ Telegram ឬតំណ t.me ដើម្បីចែករំលែក។',
    'Expected monthly salary (USD)': 'ប្រាក់ខែប្រចាំខែដែលរំពឹងទុក (ដុល្លារ)',
    'Change language': 'ប្តូរភាសា',
    'All provinces': 'ខេត្តទាំងអស់',
    'Candidate filters': 'តម្រងបេក្ខជន',
    'Maximum salary must be at least the minimum.':
        'ប្រាក់ខែអតិបរមាត្រូវតែស្មើ ឬធំជាងប្រាក់ខែអប្បបរមា។',
    'Salary type': 'ប្រភេទប្រាក់ខែ',
    'Fixed salary': 'ប្រាក់ខែថេរ',
    'Salary range': 'ចន្លោះប្រាក់ខែ',
    'Monthly salary': 'ប្រាក់ខែប្រចាំខែ',
    'Minimum salary': 'ប្រាក់ខែអប្បបរមា',
    'Maximum salary': 'ប្រាក់ខែអតិបរមា',
    'Currency': 'រូបិយប័ណ្ណ',
    'Based on experience and qualifications': 'ផ្អែកលើបទពិសោធន៍ និងគុណវុឌ្ឍិ',
    'Based on market rates': 'ផ្អែកលើអត្រាទីផ្សារ',
    'Enter a salary amount.': 'សូមបញ្ចូលចំនួនប្រាក់ខែ។',
    'Enter a valid salary amount.': 'សូមបញ្ចូលចំនួនប្រាក់ខែឱ្យបានត្រឹមត្រូវ។',
    'Enter a valid salary range in USD.':
        'សូមបញ្ចូលចន្លោះប្រាក់ខែជាដុល្លារឱ្យបានត្រឹមត្រូវ។',
    'Expected monthly salary range (USD)':
        'ចន្លោះប្រាក់ខែប្រចាំខែដែលរំពឹងទុក (USD)',
    'e.g. 600 - 700': 'ឧ. 600 - 700',
    'Edit job post': 'កែសម្រួលការប្រកាសការងារ',
    'Job post updated.': 'បានកែសម្រួលការប្រកាសការងារ។',
    'Save changes': 'រក្សាទុកការផ្លាស់ប្តូរ',
    'Maximum experience must be at least the minimum.':
        'បទពិសោធន៍អតិបរមាត្រូវតែស្មើ ឬធំជាងបទពិសោធន៍អប្បបរមា។',
    'Apply filters': 'អនុវត្តតម្រង',
    'Could not update saved candidates:':
        'មិនអាចធ្វើបច្ចុប្បន្នភាពបេក្ខជនដែលបានរក្សាទុកបានទេ៖',
    'Maximum experience (years)': 'បទពិសោធន៍អតិបរមា (ឆ្នាំ)',
    'Maximum salary (USD/month)': 'ប្រាក់ខែអតិបរមា (ដុល្លារ/ខែ)',
    'Minimum experience (years)': 'បទពិសោធន៍អប្បបរមា (ឆ្នាំ)',
    'Minimum salary (USD/month)': 'ប្រាក់ខែអប្បបរមា (ដុល្លារ/ខែ)',
    'Skill or qualification': 'ជំនាញ ឬគុណវុឌ្ឍិ',
    'No work experience details have been added.':
        'មិនទាន់មានព័ត៌មានលម្អិតអំពីបទពិសោធន៍ការងារទេ។',
    'No skills have been added.': 'មិនទាន់មានជំនាញត្រូវបានបញ្ចូលទេ។',
    'You have not applied to any jobs yet.':
        'អ្នកមិនទាន់បានដាក់ពាក្យសុំការងារណាមួយទេ។',
    'Saved jobs will appear here.': 'ការងារដែលបានរក្សាទុកនឹងបង្ហាញនៅទីនេះ។',
    'Delete resume?': 'លុបប្រវត្តិរូបមែនទេ?',
    'Deleting resume...': 'កំពុងលុបប្រវត្តិរូប...',
    'Edit resume name': 'កែឈ្មោះប្រវត្តិរូប',
    'Employer tools': 'ឧបករណ៍និយោជក',
    'Job search status': 'ស្ថានភាពស្វែងរកការងារ',
    'OK': 'យល់ព្រម',
    'Preview not available': 'មិនអាចមើលជាមុនបានទេ',
    'Profile details are not available yet.':
        'មិនទាន់មានព័ត៌មានលម្អិតប្រវត្តិរូបទេ។',
    'Resume deleted.': 'បានលុបប្រវត្តិរូប។',
    'Resume name updated.': 'បានធ្វើបច្ចុប្បន្នភាពឈ្មោះប្រវត្តិរូប។',
    'Resume name': 'ឈ្មោះប្រវត្តិរូប',
    'Resume uploaded successfully.': 'បានផ្ទុកប្រវត្តិរូបឡើងដោយជោគជ័យ។',
    'Support links are not configured in this version.':
        'មិនទាន់បានកំណត់តំណភ្ជាប់ជំនួយក្នុងកំណែនេះទេ។',
    'Task center': 'មជ្ឈមណ្ឌលកិច្ចការ',
    'Withdraw application': 'ដកពាក្យសុំការងារ',
    'Birth year': 'ឆ្នាំកំណើត',
    'Education or qualification': 'ការអប់រំ ឬគុណវុឌ្ឍិ',
    'Enter one skill per line': 'បញ្ចូលជំនាញមួយក្នុងមួយបន្ទាត់',
    'Gender': 'ភេទ',
    'Name': 'ឈ្មោះ',
    'No job categories are available right now.':
        'បច្ចុប្បន្នមិនមានប្រភេទការងារទេ។',
    'Preferred city': 'ក្រុងដែលពេញចិត្ត',
    'Preferred jobs': 'ការងារដែលពេញចិត្ត',
    'Professional headline': 'ចំណងជើងវិជ្ជាជីវៈ',
    'Profile photo': 'រូបថតប្រវត្តិរូប',
    'Select a city': 'ជ្រើសរើសក្រុង',
    'Select birth year': 'ជ្រើសរើសឆ្នាំកំណើត',
    'Years of experience': 'ចំនួនឆ្នាំបទពិសោធន៍',
    'ADMIN OVERVIEW': 'ទិដ្ឋភាពទូទៅអ្នកគ្រប់គ្រង',
    'ADMIN WORKSPACE': 'កន្លែងធ្វើការអ្នកគ្រប់គ្រង',
    'Administrator access': 'សិទ្ធិចូលប្រើរបស់អ្នកគ្រប់គ្រង',
    'All accounts': 'គណនីទាំងអស់',
    'All companies': 'ក្រុមហ៊ុនទាំងអស់',
    'All reports': 'របាយការណ៍ទាំងអស់',
    'All statuses': 'ស្ថានភាពទាំងអស់',
    'API-enforced permissions': 'សិទ្ធិដែលគ្រប់គ្រងដោយ API',
    'Approve': 'អនុម័ត',
    'Category name': 'ឈ្មោះប្រភេទ',
    'Closed': 'បានបិទ',
    'Confirm': 'បញ្ជាក់',
    'Continue': 'បន្ត',
    'Delete category': 'លុបប្រភេទ',
    'Dismiss': 'បោះបង់',
    'Dismissed': 'បានបោះបង់',
    'Draft': 'សេចក្តីព្រាង',
    'Edit category': 'កែសម្រួលប្រភេទ',
    'Filter by status': 'ត្រងតាមស្ថានភាព',
    'Loading job posts...': 'កំពុងផ្ទុកប្រកាសការងារ...',
    'Manage users, moderation, and platform activity.':
        'គ្រប់គ្រងអ្នកប្រើប្រាស់ ការត្រួតពិនិត្យ និងសកម្មភាពវេទិកា។',
    'Mark reviewed': 'សម្គាល់ថាបានពិនិត្យ',
    'Next page': 'ទំព័របន្ទាប់',
    'Not verified': 'មិនទាន់ផ្ទៀងផ្ទាត់',
    'Open navigation menu': 'បើកម៉ឺនុយរុករក',
    'Platform overview': 'ទិដ្ឋភាពទូទៅវេទិកា',
    'Previous page': 'ទំព័រមុន',
    'Refresh': 'ផ្ទុកឡើងវិញ',
    'Reject': 'បដិសេធ',
    'Rejected': 'បានបដិសេធ',
    'Resolve': 'ដោះស្រាយ',
    'Resolved': 'បានដោះស្រាយ',
    'Review posts': 'ពិនិត្យប្រកាស',
    'Reviewed': 'បានពិនិត្យ',
    'Suspended': 'បានផ្អាក',
    'Verification status': 'ស្ថានភាពផ្ទៀងផ្ទាត់',
    'Verified': 'បានផ្ទៀងផ្ទាត់',
    'View all': 'មើលទាំងអស់',
    'Send a message to start the conversation.':
        'ផ្ញើសារដើម្បីចាប់ផ្តើមការសន្ទនា។',
    'Send message': 'ផ្ញើសារ',
    'Write a message': 'សរសេរសារ',
    'Your conversations will appear here': 'ការសន្ទនារបស់អ្នកនឹងបង្ហាញនៅទីនេះ',
    'Category': 'ប្រភេទ',
    'Create job post': 'បង្កើតប្រកាសការងារ',
    'Create job': 'បង្កើតការងារ',
    'Description': 'សេចក្តីពិពណ៌នា',
    'Experience level': 'កម្រិតបទពិសោធន៍',
    'Job post actions': 'សកម្មភាពប្រកាសការងារ',
    'Job post deleted.': 'បានលុបប្រកាសការងារ។',
    'Job post submitted for review.': 'បានដាក់ប្រកាសការងារដើម្បីពិនិត្យ។',
    'Job title': 'ចំណងជើងការងារ',
    'Job type': 'ប្រភេទការងារ',
    'Location': 'ទីតាំង',
    'Requirements (optional)': 'តម្រូវការ (ស្រេចចិត្ត)',
    'Submit for review': 'ដាក់ស្នើដើម្បីពិនិត្យ',
    'You have not posted any jobs yet.': 'អ្នកមិនទាន់បានប្រកាសការងារណាមួយទេ។',
    'About Company': 'អំពីក្រុមហ៊ុន',
    'A stronger CV brings better job chances':
        'ប្រវត្តិរូបសង្ខេបកាន់តែល្អ បង្កើនឱកាសការងារ',
    'Complete': 'បញ្ចប់',
    'Company information is not available yet.':
        'មិនទាន់មានព័ត៌មានក្រុមហ៊ុនទេ។',
    'Apply for this position': 'ដាក់ពាក្យសម្រាប់មុខតំណែងនេះ',
    'Cover letter (optional)': 'លិខិតណែនាំ (ស្រេចចិត្ត)',
    'Submit Application': 'ដាក់ពាក្យសុំការងារ',
    'Upload a resume before applying.': 'ផ្ទុកប្រវត្តិរូបឡើងមុនពេលដាក់ពាក្យ។',
    'View company': 'មើលក្រុមហ៊ុន',
    'Mark all read': 'សម្គាល់ទាំងអស់ថាបានអាន',
    'All notifications marked as read.':
        'បានសម្គាល់ការជូនដំណឹងទាំងអស់ថាបានអាន។',
    'Application Status Updated': 'បានធ្វើបច្ចុប្បន្នភាពស្ថានភាពពាក្យសុំ',
    'New Message': 'សារថ្មី',
    'Job Post Moderated': 'បានពិនិត្យប្រកាសការងារ',
    'New Job Application': 'ពាក្យសុំការងារថ្មី',
    'Company Verified': 'បានផ្ទៀងផ្ទាត់ក្រុមហ៊ុន',
    'Company Verification Removed': 'បានដកការផ្ទៀងផ្ទាត់ក្រុមហ៊ុន',
    'You have no notifications.': 'អ្នកមិនមានការជូនដំណឹងទេ។',
    'Please enter a valid email address': 'សូមបញ្ចូលអាសយដ្ឋានអ៊ីមែលត្រឹមត្រូវ',
    'Password must be at least 6 characters':
        'ពាក្យសម្ងាត់ត្រូវមានយ៉ាងតិច ៦ តួអក្សរ',
    'Enter your company name.': 'បញ្ចូលឈ្មោះក្រុមហ៊ុនរបស់អ្នក។',
    'Enter your full name': 'បញ្ចូលឈ្មោះពេញរបស់អ្នក',
    'Enter a valid email address': 'បញ្ចូលអាសយដ្ឋានអ៊ីមែលត្រឹមត្រូវ',
    'Use at least 8 characters': 'ប្រើយ៉ាងតិច ៨ តួអក្សរ',
    'Passwords do not match': 'ពាក្យសម្ងាត់មិនត្រូវគ្នាទេ',
    'Enter your name.': 'បញ្ចូលឈ្មោះរបស់អ្នក។',
    'Enter a number from 0 to 60.': 'បញ្ចូលលេខចាប់ពី ០ ដល់ ៦០។',
    'Enter no more than 30 skills.': 'បញ្ចូលជំនាញមិនលើសពី ៣០។',
    'Each skill must be 60 characters or fewer.':
        'ជំនាញនីមួយៗត្រូវមានមិនលើសពី ៦០ តួអក្សរ។',
    'Enter no more than 20 work experience entries.':
        'បញ្ចូលបទពិសោធន៍ការងារមិនលើសពី ២០។',
    'Each entry must be 500 characters or fewer.':
        'ធាតុនីមួយៗត្រូវមានមិនលើសពី ៥០០ តួអក្សរ។',
    'Enter a valid amount in USD.': 'បញ្ចូលចំនួនទឹកប្រាក់ដុល្លារត្រឹមត្រូវ។',
    'Enter a whole number.': 'បញ្ចូលចំនួនគត់។',
    'Enter zero or more.': 'បញ្ចូលសូន្យ ឬចំនួនធំជាងសូន្យ។',
    'Load more saved candidates': 'ផ្ទុកបេក្ខជនដែលបានរក្សាទុកបន្ថែម',
    'Approve job post': 'អនុម័តប្រកាសការងារ',
    'Reject job post': 'បដិសេធប្រកាសការងារ',
    'Note for employer (optional)': 'កំណត់សម្គាល់សម្រាប់និយោជក (ស្រេចចិត្ត)',
    'Job post approved.': 'បានអនុម័តប្រកាសការងារ។',
    'Job post rejected.': 'បានបដិសេធប្រកាសការងារ។',
    'Report marked': 'បានសម្គាល់របាយការណ៍',
    'This file is not a readable PDF.': 'ឯកសារនេះមិនមែនជា PDF ដែលអាចអានបានទេ។',
    'Could not load this resume:': 'មិនអាចផ្ទុកប្រវត្តិរូបនេះបានទេ៖',
    'Could not open this PDF:': 'មិនអាចបើក PDF នេះបានទេ៖',
    'Suspend': 'ផ្អាក',
    'Restore': 'ស្តារឡើងវិញ',
    'Account status updated.': 'បានធ្វើបច្ចុប្បន្នភាពស្ថានភាពគណនី។',
    'Company verified.': 'បានផ្ទៀងផ្ទាត់ក្រុមហ៊ុន។',
    'Company verification removed.': 'បានដកការផ្ទៀងផ្ទាត់ក្រុមហ៊ុន។',
    'Category activated.': 'បានបើកដំណើរការប្រភេទ។',
    'Category deactivated.': 'បានបិទដំណើរការប្រភេទ។',
    'Category added.': 'បានបន្ថែមប្រភេទ។',
    'Category updated.': 'បានធ្វើបច្ចុប្បន្នភាពប្រភេទ។',
    'Category deleted.': 'បានលុបប្រភេទ។',
    'Could not load saved candidates:':
        'មិនអាចផ្ទុកបេក្ខជនដែលបានរក្សាទុកបានទេ៖',
    'The change was saved, but some app data could not refresh:':
        'បានរក្សាទុកការផ្លាស់ប្តូរ ប៉ុន្តែមិនអាចផ្ទុកទិន្នន័យកម្មវិធីមួយចំនួនឡើងវិញបានទេ៖',
    'The change was saved, but statistics did not refresh:':
        'បានរក្សាទុកការផ្លាស់ប្តូរ ប៉ុន្តែមិនអាចផ្ទុកស្ថិតិឡើងវិញបានទេ៖',
    'The change was saved, but public data could not refresh:':
        'បានរក្សាទុកការផ្លាស់ប្តូរ ប៉ុន្តែមិនអាចផ្ទុកទិន្នន័យសាធារណៈឡើងវិញបានទេ៖',
    'Delete': 'លុប',
    'Platform administrator': 'អ្នកគ្រប់គ្រងវេទិកា',
    'Personal information saved.': 'បានរក្សាទុកព័ត៌មានផ្ទាល់ខ្លួន។',
    'Personal information could not be loaded.':
        'មិនអាចផ្ទុកព័ត៌មានផ្ទាល់ខ្លួនបានទេ។',
    'JobConnect': 'JobConnect',
    'Published': 'បានផ្សព្វផ្សាយ',
    'Delete job post': 'លុបប្រកាសការងារ',
    'Active': 'សកម្ម',
    'Add category': 'បន្ថែមប្រភេទ',
    'Open': 'បើក',
    'No active job categories are available.': 'មិនមានប្រភេទការងារសកម្មទេ។',
    'Application submitted successfully.': 'បានដាក់ពាក្យសុំការងារដោយជោគជ័យ។',
    'Could not delete resume:': 'មិនអាចលុបប្រវត្តិរូបបានទេ៖',
    'Could not upload resume:': 'មិនអាចផ្ទុកប្រវត្តិរូបឡើងបានទេ៖',
    'Could not save personal information:':
        'មិនអាចរក្សាទុកព័ត៌មានផ្ទាល់ខ្លួនបានទេ៖',
    'Invalid email or password.': 'អ៊ីមែល ឬពាក្យសម្ងាត់មិនត្រឹមត្រូវ។',
    'Your account has been suspended.': 'គណនីរបស់អ្នកត្រូវបានផ្អាក។',
    'Logged out successfully.': 'បានចាកចេញពីគណនីដោយជោគជ័យ។',
    'A fixed salary amount is required.': 'សូមបញ្ចូលចំនួនប្រាក់ខែថេរ។',
    'The salary max must be greater than or equal to salary min.':
        'ប្រាក់ខែអតិបរមាត្រូវស្មើ ឬធំជាងប្រាក់ខែអប្បបរមា។',
    'The maximum salary must be at least the minimum salary.':
        'ប្រាក់ខែអតិបរមាត្រូវតែយ៉ាងហោចណាស់ស្មើនឹងប្រាក់ខែអប្បបរមា។',
    'Maximum expected salary must be at least the minimum.':
        'ប្រាក់ខែរំពឹងទុកអតិបរមាត្រូវស្មើ ឬធំជាងអប្បបរមា។',
    'Rejected jobs cannot be published directly without admin review.':
        'ការងារដែលត្រូវបានបដិសេធមិនអាចផ្សព្វផ្សាយដោយផ្ទាល់ដោយគ្មានការពិនិត្យពីអ្នកគ្រប់គ្រងឡើយ។',
    'Job deleted.': 'បានលុបការងារ។',
    'Cannot send a message to yourself.': 'អ្នកមិនអាចផ្ញើសារទៅខ្លួនឯងបានទេ។',
    'Cannot send a message to a suspended user.':
        'មិនអាចផ្ញើសារទៅអ្នកប្រើប្រាស់ដែលត្រូវបានផ្អាកបានទេ។',
    'You are not authorized to link this application to the message.':
        'អ្នកមិនមានសិទ្ធិភ្ជាប់ពាក្យសុំនេះទៅនឹងសារទេ។',
    'Cannot delete a category that has jobs assigned.':
        'មិនអាចលុបប្រភេទដែលមានការងារភ្ជាប់បានទេ។',
    'Forbidden.': 'អ្នកមិនមានសិទ្ធិអនុវត្តសកម្មភាពនេះទេ។',
    'Minimum salary cannot exceed maximum salary.':
        'ប្រាក់ខែអប្បបរមាមិនអាចធំជាងប្រាក់ខែអតិបរមាបានទេ។',
    'Minimum experience cannot exceed maximum experience.':
        'បទពិសោធន៍អប្បបរមាមិនអាចលើសពីបទពិសោធន៍អតិបរមាបានទេ។',
    'Only published jobs can be saved.':
        'អាចរក្សាទុកបានតែការងារដែលបានផ្សព្វផ្សាយប៉ុណ្ណោះ។',
    'Job saved.': 'បានរក្សាទុកការងារ។',
    'Job removed from saved list.': 'បានដកការងារចេញពីបញ្ជីដែលបានរក្សាទុក។',
    'Cannot delete a resume that is attached to existing job applications.':
        'មិនអាចលុបប្រវត្តិរូបដែលភ្ជាប់នឹងពាក្យសុំការងារដែលមានស្រាប់បានទេ។',
    'This application can no longer be withdrawn.':
        'មិនអាចដកពាក្យសុំនេះវិញបានទៀតទេ។',
    'This job is not accepting applications.': 'ការងារនេះមិនទទួលពាក្យសុំទេ។',
    'The application deadline has passed.':
        'ថ្ងៃផុតកំណត់ដាក់ពាក្យបានកន្លងផុតហើយ។',
    'You have already applied for this job.':
        'អ្នកបានដាក់ពាក្យសម្រាប់ការងារនេះរួចហើយ។',
    'Selected resume does not belong to you.':
        'ប្រវត្តិរូបដែលបានជ្រើសរើសមិនមែនជារបស់អ្នកទេ។',
    'You cannot report your own account.':
        'អ្នកមិនអាចរាយការណ៍គណនីរបស់ខ្លួនឯងបានទេ។',
    'Reported item not found.': 'រកមិនឃើញធាតុដែលបានរាយការណ៍ទេ។',
    'You already have an open report for this item.':
        'អ្នកមានរបាយការណ៍ដែលកំពុងបើកសម្រាប់ធាតុនេះរួចហើយ។',
    'Cannot change your own status.':
        'អ្នកមិនអាចផ្លាស់ប្តូរស្ថានភាពរបស់ខ្លួនឯងបានទេ។',
    'Action failed:': 'សកម្មភាពបរាជ័យ៖',
    'Could not send message:': 'មិនអាចផ្ញើសារបានទេ៖',
    'Could not create job post:': 'មិនអាចបង្កើតប្រកាសការងារបានទេ៖',
    'Job status changed to': 'ស្ថានភាពការងារបានប្តូរទៅជា',
    'Could not update job:': 'មិនអាចធ្វើបច្ចុប្បន្នភាពការងារបានទេ៖',
    'Delete job post?': 'លុបប្រកាសការងារមែនទេ?',
    'Could not delete job:': 'មិនអាចលុបការងារបានទេ៖',
    'Could not load resumes:': 'មិនអាចផ្ទុកប្រវត្តិរូបបានទេ៖',
    'Could not load job details:': 'មិនអាចផ្ទុកព័ត៌មានលម្អិតការងារបានទេ៖',
    'Could not save this job:': 'មិនអាចរក្សាទុកការងារនេះបានទេ៖',
    'Could not update notifications:':
        'មិនអាចធ្វើបច្ចុប្បន្នភាពការជូនដំណឹងបានទេ៖',
    'Could not remove saved candidate:':
        'មិនអាចដកបេក្ខជនចេញពីបញ្ជីរក្សាទុកបានទេ៖',
    'Could not load messages:': 'មិនអាចផ្ទុកសារបានទេ៖',
    'Could not reach server': 'មិនអាចភ្ជាប់ទៅម៉ាស៊ីនមេបានទេ',
    'No file selected for upload.': 'មិនបានជ្រើសរើសឯកសារសម្រាប់ផ្ទុកឡើងទេ។',
    'No deadline': 'គ្មានកាលកំណត់',
    'Just now': 'ឥឡូវនេះ',
    'The server did not return a file.':
        'ម៉ាស៊ីនមេមិនបានបញ្ជូនឯកសារត្រឡប់មកវិញទេ។',
    'The downloaded file is empty.': 'ឯកសារដែលបានទាញយកគឺទទេ។',
    'Request timed out.': 'សំណើអស់ពេលកំណត់។',
    'Upload timed out. Check that the Laravel server is running.':
        'ការផ្ទុកឡើងអស់ពេលកំណត់។ សូមពិនិត្យថាម៉ាស៊ីនមេ Laravel កំពុងដំណើរការ។',
    'Network error:': 'បញ្ហាបណ្តាញ៖',
    'Cannot reach server at': 'មិនអាចភ្ជាប់ទៅម៉ាស៊ីនមេនៅ',
    'Server returned status': 'ម៉ាស៊ីនមេបានត្រឡប់ស្ថានភាព',
    'The server returned an invalid success indicator.':
        'ម៉ាស៊ីនមេបានបញ្ជូនសញ្ញាជោគជ័យមិនត្រឹមត្រូវ។',
    'Save job': 'រក្សាទុកការងារ',
    'Remove bookmark': 'ដកចំណាំចេញ',
    'Negotiable': 'អាចចរចាបាន',
    'Competitive': 'ប្រកួតប្រជែង',
    'Negotiable - Based on experience and qualifications':
        'អាចចរចាបាន · ផ្អែកលើបទពិសោធន៍ និងគុណវុឌ្ឍិ',
    'Competitive - Based on market rates':
        'ប្រាក់ខែប្រកួតប្រជែង · ផ្អែកលើអត្រាទីផ្សារ',
    'Already applied': 'បានដាក់ពាក្យរួចហើយ',
    'Application Shortlisted!': 'ពាក្យសុំការងារត្រូវបានជ្រើសរើសបឋម!',
    'MekongTech Solutions shortlisted your application for Junior Flutter Mobile Developer.':
        'ក្រុមហ៊ុន MekongTech Solutions បានជ្រើសរើសពាក្យសុំរបស់អ្នកបឋមសម្រាប់មុខតំណែង Junior Flutter Mobile Developer។',
    'New message from MekongTech HR': 'សារថ្មីពីផ្នែកធនធានមនុស្ស MekongTech',
    'Are you available this Thursday at 2:00 PM?':
        'តើអ្នកទំនេរនៅថ្ងៃព្រហស្បតិ៍នេះម៉ោង ២ រសៀលទេ?',
    'Pending': 'កំពុងរង់ចាំ',
    'Reviewing': 'កំពុងពិនិត្យ',
    'Shortlisted': 'បានជ្រើសរើសបឋម',
    'Interview': 'សម្ភាសន៍',
    'Accepted': 'បានទទួលយក',
    'Withdrawn': 'បានដកពាក្យ',
    'Connect to view registered candidates':
        'ភ្ជាប់ដើម្បីមើលបេក្ខជនដែលបានចុះឈ្មោះ',
    'Employer access required': 'ត្រូវការសិទ្ធិនិយោជក',
    'Sign in to view candidate profiles':
        'សូមចូលគណនីដើម្បីមើលប្រវត្តិរូបបេក្ខជន',
    'Candidate profiles are available to registered accounts.':
        'ប្រវត្តិរូបបេក្ខជនអាចមើលបានដោយគណនីដែលបានចុះឈ្មោះ។',
    'Registered candidate profiles are available to employer accounts.':
        'ប្រវត្តិរូបបេក្ខជនដែលបានចុះឈ្មោះមានសម្រាប់គណនីនិយោជក។',
    'The talent directory shows real job seeker profiles from the connected Laravel API. Sample candidate data is not used here.':
        'បញ្ជីបេក្ខជនបង្ហាញប្រវត្តិរូបអ្នកស្វែងរកការងារពិតពី Laravel API ដែលបានភ្ជាប់។ មិនប្រើទិន្នន័យគំរូនៅទីនេះទេ។',
    'Back to dashboard': 'ត្រឡប់ទៅផ្ទាំងគ្រប់គ្រង',
    'Add job category': 'បន្ថែមប្រភេទការងារ',
    'Enter a category name.': 'បញ្ចូលឈ្មោះប្រភេទ។',
    'Job post status': 'ស្ថានភាពប្រកាសការងារ',
    'Latest job posts': 'ប្រកាសការងារថ្មីៗ',
    'No jobs are available.': 'មិនមានការងារទេ។',
    'Search job posts': 'ស្វែងរកប្រកាសការងារ',
    'No job posts found.': 'រកមិនឃើញប្រកាសការងារទេ។',
    'Search companies by name or location': 'ស្វែងរកក្រុមហ៊ុនតាមឈ្មោះ ឬទីតាំង',
    'No companies found.': 'រកមិនឃើញក្រុមហ៊ុនទេ។',
    'Search categories': 'ស្វែងរកប្រភេទ',
    'No job categories found.': 'រកមិនឃើញប្រភេទការងារទេ។',
    'Search reports by reason or reporter':
        'ស្វែងរករបាយការណ៍តាមមូលហេតុ ឬអ្នករាយការណ៍',
    'No reports found.': 'រកមិនឃើញរបាយការណ៍ទេ។',
    'Statistics not loaded.': 'មិនទាន់បានផ្ទុកស្ថិតិទេ។',
    'Signed-in administrator': 'អ្នកគ្រប់គ្រងដែលបានចូលគណនី',
    'Available permissions': 'សិទ្ធិដែលមាន',
    'Moderate job posts': 'ត្រួតពិនិត្យប្រកាសការងារ',
    'Manage job seeker and employer accounts':
        'គ្រប់គ្រងគណនីអ្នកស្វែងរកការងារ និងនិយោជក',
    'Verify companies': 'ផ្ទៀងផ្ទាត់ក្រុមហ៊ុន',
    'Manage job categories': 'គ្រប់គ្រងប្រភេទការងារ',
    'Review reported jobs': 'ពិនិត្យការងារដែលបានរាយការណ៍',
    'View platform reports and statistics': 'មើលរបាយការណ៍ និងស្ថិតិវេទិកា',
    'Account active': 'គណនីសកម្ម',
    'Update report': 'ធ្វើបច្ចុប្បន្នភាពរបាយការណ៍',
    'No matching jobs found': 'រកមិនឃើញការងារដែលត្រូវនឹងលក្ខខណ្ឌទេ',
    'Try another keyword, category, or province in Cambodia.':
        'សាកល្បងពាក្យគន្លឹះ ប្រភេទ ឬខេត្តផ្សេងទៀតនៅកម្ពុជា។',
    'Reset Filters': 'កំណត់តម្រងឡើងវិញ',
    'Admin workspace': 'កន្លែងធ្វើការអ្នកគ្រប់គ្រង',
    'Post job': 'ប្រកាសការងារ',
    'Create employer account': 'បង្កើតគណនីនិយោជក',
    'Manage jobs': 'គ្រប់គ្រងការងារ',
    'Employer sign up': 'ចុះឈ្មោះជានិយោជក',
    'Please enter a category name.': 'សូមបញ្ចូលឈ្មោះប្រភេទ។',
    'e.g. Looking for a marketing role': 'ឧ. កំពុងស្វែងរកការងារផ្នែកទីផ្សារ',
    'Accountant, Mobile Developer, ...':
        'គណនេយ្យករ អ្នកអភិវឌ្ឍន៍កម្មវិធីទូរស័ព្ទ ...',
    'Chat with': 'ជជែកជាមួយ',
  };

  static String translate(String source) {
    if (language.value != 'km') return source;
    final exact = _km[source];
    if (exact != null) return exact;
    if (source.isNotEmpty) {
      final titleCase = '${source[0].toUpperCase()}${source.substring(1)}';
      final normalized = _km[titleCase];
      if (normalized != null) return normalized;
    }
    final pageMatch = RegExp(r'^Page (\d+) of (\d+)$').firstMatch(source);
    if (pageMatch != null) {
      return 'ទំព័រ ${pageMatch[1]} នៃ ${pageMatch[2]}';
    }
    final matchingJobs = RegExp(r'^(\d+) matching jobs$').firstMatch(source);
    if (matchingJobs != null) {
      return 'ការងារដែលត្រូវនឹងលក្ខខណ្ឌ៖ ${matchingJobs[1]}';
    }
    final noAccounts = RegExp(r'^No (.+) accounts found\.$').firstMatch(source);
    if (noAccounts != null) {
      final role = noAccounts[1] == 'job seeker'
          ? 'អ្នកស្វែងរកការងារ'
          : noAccounts[1] == 'employer'
          ? 'និយោជក'
          : noAccounts[1]!;
      return 'រកមិនឃើញគណនី $role ទេ។';
    }
    final searchAccounts = RegExp(
      r'^Search (.+) accounts by name or email$',
    ).firstMatch(source);
    if (searchAccounts != null) {
      final role = searchAccounts[1] == 'job seeker'
          ? 'អ្នកស្វែងរកការងារ'
          : searchAccounts[1] == 'employer'
          ? 'និយោជក'
          : searchAccounts[1]!;
      return 'ស្វែងរកគណនី $role តាមឈ្មោះ ឬអ៊ីមែល';
    }
    final timeout = RegExp(
      r'^Request timed out\. Verify your Laravel server URL \((.+)\)\.$',
    ).firstMatch(source);
    if (timeout != null) {
      return 'សំណើអស់ពេលកំណត់។ សូមពិនិត្យ URL ម៉ាស៊ីនមេ Laravel (${timeout[1]})។';
    }
    final serverStatus = RegExp(
      r'^Server returned status (\d+)$',
    ).firstMatch(source);
    if (serverStatus != null) {
      return 'ម៉ាស៊ីនមេបានត្រឡប់ស្ថានភាព ${serverStatus[1]}';
    }
    final openPositions = RegExp(
      r'^Open Positions \((\d+)\)$',
    ).firstMatch(source);
    if (openPositions != null) {
      return 'មុខតំណែងទំនេរ (${openPositions[1]})';
    }
    final deleteConfirmation = RegExp(
      r'^Delete .(.+). This cannot be undone\.$',
    ).firstMatch(source);
    if (deleteConfirmation != null) {
      return 'លុប “${deleteConfirmation[1]}” មែនទេ? មិនអាចត្រឡប់វិញបានទេ។';
    }
    final resumeRemoval = RegExp(
      r'^"(.+)" will be permanently removed\. A resume attached to an existing application cannot be deleted\.$',
    ).firstMatch(source);
    if (resumeRemoval != null) {
      return '"${resumeRemoval[1]}" នឹងត្រូវបានលុបជាអចិន្ត្រៃយ៍។ មិនអាចលុបប្រវត្តិរូបដែលបានភ្ជាប់ទៅពាក្យសុំការងារដែលមានស្រាប់បានទេ។';
    }
    final setStatus = RegExp(
      r'^Set (draft|published|closed)$',
    ).firstMatch(source);
    if (setStatus != null) {
      final status = setStatus[1]!;
      final key = '${status[0].toUpperCase()}${status.substring(1)}';
      return 'កំណត់ជា ${_km[key] ?? status}';
    }
    final jobStatus = RegExp(
      r'^Job status changed to (draft|published|scheduled|expired|closed|rejected)\.$',
    ).firstMatch(source);
    if (jobStatus != null) {
      final statusCode = jobStatus[1]!;
      final key = '${statusCode[0].toUpperCase()}${statusCode.substring(1)}';
      final status = _km[key] ?? statusCode;
      return 'ស្ថានភាពការងារបានប្តូរទៅជា $status។';
    }
    final newMessage = RegExp(
      r'^(.+) sent you a message\.$',
    ).firstMatch(source);
    if (newMessage != null) return '${newMessage[1]} បានផ្ញើសារមកអ្នក។';
    final newApplication = RegExp(
      r'^(.+) applied for (.+)\.$',
    ).firstMatch(source);
    if (newApplication != null) {
      return '${newApplication[1]} បានដាក់ពាក្យសម្រាប់ការងារ ${newApplication[2]}។';
    }
    final applicationStatus = RegExp(
      r'^Your application for (.+) is now ([a-z_]+)\.$',
    ).firstMatch(source);
    if (applicationStatus != null) {
      final statusCode = applicationStatus[2]!;
      final statusKey = statusCode
          .split('_')
          .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
          .join(' ');
      return 'ពាក្យសុំការងាររបស់អ្នកសម្រាប់ ${applicationStatus[1]} ឥឡូវនេះមានស្ថានភាព ${_km[statusKey] ?? statusKey}។';
    }
    final jobModerated = RegExp(
      r'^Your job "(.+)" status is now (draft|published|scheduled|expired|closed|rejected)\.(?: Note: (.+))?$',
    ).firstMatch(source);
    if (jobModerated != null) {
      final statusCode = jobModerated[2]!;
      final statusKey =
          '${statusCode[0].toUpperCase()}${statusCode.substring(1)}';
      final note = jobModerated[3];
      return 'ប្រកាសការងារ "${jobModerated[1]}" មានស្ថានភាព ${_km[statusKey] ?? statusCode}។${note == null ? '' : ' ចំណាំ៖ $note'}';
    }
    final companyVerified = RegExp(
      r'^Your company "(.+)" has been verified by an administrator\.$',
    ).firstMatch(source);
    if (companyVerified != null) {
      return 'ក្រុមហ៊ុន "${companyVerified[1]}" របស់អ្នកត្រូវបានអ្នកគ្រប់គ្រងផ្ទៀងផ្ទាត់។';
    }
    final companyVerificationRemoved = RegExp(
      r'^Verification badge was removed from "(.+)"\.$',
    ).firstMatch(source);
    if (companyVerificationRemoved != null) {
      return 'បានដកស្លាកផ្ទៀងផ្ទាត់ចេញពី "${companyVerificationRemoved[1]}"។';
    }
    final salaryFrom = RegExp(r'^From (.+) / mo$').firstMatch(source);
    if (salaryFrom != null) return 'ចាប់ពី ${salaryFrom[1]} / ខែ';
    final salaryTo = RegExp(r'^Up to (.+) / mo$').firstMatch(source);
    if (salaryTo != null) return 'រហូតដល់ ${salaryTo[1]} / ខែ';
    final fixedSalary = RegExp(r'^Fixed: (.+) / mo$').firstMatch(source);
    if (fixedSalary != null) return 'ប្រាក់ខែថេរ៖ ${fixedSalary[1]} / ខែ';
    final salaryRange = RegExp(r'^Range: (.+) - (.+) / mo$').firstMatch(source);
    if (salaryRange != null) {
      return 'ចន្លោះប្រាក់ខែ៖ ${salaryRange[1]} - ${salaryRange[2]} / ខែ';
    }
    if (source.startsWith('Last active ')) {
      return 'សកម្មចុងក្រោយ ${translate(source.substring('Last active '.length))}';
    }
    final relativeTime = RegExp(r'^(\d+)(m|h|d) ago$').firstMatch(source);
    if (relativeTime != null) {
      final unit = switch (relativeTime[2]) {
        'm' => 'នាទីមុន',
        'h' => 'ម៉ោងមុន',
        _ => 'ថ្ងៃមុន',
      };
      return '${relativeTime[1]} $unit';
    }
    for (final entry in _km.entries) {
      final prefix = '${entry.key} ';
      if (source.startsWith(prefix)) {
        return '${entry.value} ${source.substring(prefix.length)}';
      }
    }
    return source;
  }

  static String get languageLabel => language.value == 'km' ? 'ខ្មែរ' : 'EN';
}

String tr(String source) => AppLocalizations.translate(source);
