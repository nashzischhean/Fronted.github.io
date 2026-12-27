import '../models/application_model.dart';
import '../models/company_model.dart';
import '../models/job_model.dart';
import '../models/message_model.dart';
import '../models/notification_model.dart';
import '../models/resume_model.dart';
import '../models/user_model.dart';

/// Realistic Cambodian seed data for Demo Mode and widget tests.
class MockSeedData {
  MockSeedData._();

  static const demoUser = UserModel(
    id: 101,
    name: 'Sokha Chan',
    email: 'sokha.chan@example.com',
    role: 'job_seeker',
    phone: '012 345 678',
  );

  static const demoProfile = JobSeekerProfileModel(
    id: 1,
    userId: 101,
    headline: 'Final-Year CS Student • Flutter & Laravel Developer',
    bio:
        'Passionate mobile and web developer based in Phnom Penh seeking a software engineering role in Cambodia.',
    gender: 'male',
    location: 'Phnom Penh',
    education: 'BSc in Computer Science — Royal University of Phnom Penh',
    experienceYears: 1,
    skills: ['Flutter', 'Dart', 'Laravel', 'PHP', 'MySQL', 'REST API'],
    expectedSalary: 650,
    portfolioUrl: 'https://github.com/sokha-dev',
  );

  static const List<CategoryModel> categories = [
    CategoryModel(
      id: 1,
      name: 'Information Technology',
      slug: 'information-technology',
      icon: 'code',
      jobsCount: 3,
    ),
    CategoryModel(
      id: 2,
      name: 'Banking & Finance',
      slug: 'banking-finance',
      icon: 'account_balance',
      jobsCount: 1,
    ),
    CategoryModel(
      id: 3,
      name: 'Sales & Marketing',
      slug: 'sales-marketing',
      icon: 'campaign',
      jobsCount: 1,
    ),
    CategoryModel(
      id: 4,
      name: 'Design & Creative',
      slug: 'design-creative',
      icon: 'palette',
      jobsCount: 1,
    ),
    CategoryModel(
      id: 5,
      name: 'Hospitality & Tourism',
      slug: 'hospitality-tourism',
      icon: 'hotel',
      jobsCount: 1,
    ),
  ];

  static const List<CompanyModel> companies = [
    CompanyModel(
      id: 1,
      userId: 201,
      name: 'MekongTech Solutions',
      slug: 'mekongtech-solutions',
      industry: 'Software & FinTech',
      companySize: '51-200 employees',
      location: 'Phnom Penh',
      website: 'https://mekongtech.example.kh',
      email: 'hr@mekongtech.example.kh',
      phone: '023 880 123',
      description:
          'Building modern digital payment and enterprise software solutions across Cambodia.',
      isVerified: true,
    ),
    CompanyModel(
      id: 2,
      userId: 202,
      name: 'Angkor Commercial Bank',
      slug: 'angkor-commercial-bank',
      industry: 'Banking & Finance',
      companySize: '201-500 employees',
      location: 'Phnom Penh',
      website: 'https://acb.example.kh',
      email: 'careers@acb.example.kh',
      phone: '023 990 456',
      description:
          'Trusted digital banking partner serving individuals and SMEs in all 25 provinces.',
      isVerified: true,
    ),
    CompanyModel(
      id: 3,
      userId: 203,
      name: 'Bayon Creative Studio',
      slug: 'bayon-creative-studio',
      industry: 'Digital Agency',
      companySize: '11-50 employees',
      location: 'Siem Reap',
      website: 'https://bayoncreative.example.kh',
      email: 'jobs@bayoncreative.example.kh',
      phone: '063 760 222',
      description:
          'Creative UI/UX, branding, and digital marketing studio headquartered in Siem Reap.',
      isVerified: false,
    ),
    CompanyModel(
      id: 4,
      userId: 204,
      name: 'Coastal Logistics Cambodia',
      slug: 'coastal-logistics-cambodia',
      industry: 'Logistics & Supply Chain',
      companySize: '51-200 employees',
      location: 'Preah Sihanouk',
      email: 'talent@coastallogistics.example.kh',
      phone: '034 933 888',
      description:
          'Port logistics, warehousing, and freight coordination in Preah Sihanouk and Phnom Penh.',
      isVerified: true,
    ),
  ];

  static List<JobModel> buildInitialJobs() {
    final now = DateTime.now();
    return [
      JobModel(
        id: 1,
        companyId: 1,
        categoryId: 1,
        title: 'Junior Flutter Mobile Developer',
        slug: 'junior-flutter-mobile-developer-1',
        description:
            'Join our mobile engineering squad in Phnom Penh to build and maintain customer-facing Flutter applications connected to Laravel REST APIs.',
        requirements:
            '• Bachelor degree or final-year student in Computer Science\n• Solid understanding of Flutter widgets, state management, and REST APIs\n• Familiarity with Git and JSON debugging',
        responsibilities:
            '• Build responsive Android and iOS screens in Flutter\n• Integrate RESTful endpoints and handle validation/loading states\n• Collaborate with backend and UI/UX teammates',
        location: 'Phnom Penh',
        jobType: 'full_time',
        experienceLevel: 'junior',
        salaryMin: 550,
        salaryMax: 900,
        vacanciesCount: 2,
        deadline: now.add(const Duration(days: 24)),
        viewsCount: 245,
        isSaved: true,
        hasApplied: true,
        applicationStatus: 'shortlisted',
        createdAt: now.subtract(const Duration(days: 2)),
        company: companies[0],
        category: categories[0],
      ),
      JobModel(
        id: 2,
        companyId: 1,
        categoryId: 1,
        title: 'Laravel Backend Developer',
        slug: 'laravel-backend-developer-2',
        description:
            'Develop secure, scalable REST APIs and admin dashboards using Laravel, PHP 8.3, and MySQL.',
        requirements:
            '• 1+ year experience with Laravel and Eloquent ORM\n• Strong MySQL schema design and query optimization\n• Experience with Sanctum authentication and Postman',
        responsibilities:
            '• Design database migrations and REST endpoints\n• Write automated feature tests\n• Implement role-based authorization and secure file uploads',
        location: 'Phnom Penh',
        jobType: 'full_time',
        experienceLevel: 'mid',
        salaryMin: 800,
        salaryMax: 1400,
        vacanciesCount: 1,
        deadline: now.add(const Duration(days: 30)),
        viewsCount: 312,
        createdAt: now.subtract(const Duration(days: 1)),
        company: companies[0],
        category: categories[0],
      ),
      JobModel(
        id: 3,
        companyId: 2,
        categoryId: 2,
        title: 'Credit & Risk Analyst',
        slug: 'credit-risk-analyst-3',
        description:
            'Evaluate SME loan applications, analyze financial statements, and support credit committees in Phnom Penh.',
        requirements:
            '• Degree in Banking, Finance, or Accounting\n• Strong Excel and analytical skills\n• Good communication in Khmer and English',
        responsibilities:
            '• Review borrower financial documents\n• Prepare credit risk assessment reports\n• Monitor portfolio health',
        location: 'Phnom Penh',
        jobType: 'full_time',
        experienceLevel: 'junior',
        salaryMin: 500,
        salaryMax: 750,
        vacanciesCount: 3,
        deadline: now.add(const Duration(days: 18)),
        viewsCount: 180,
        createdAt: now.subtract(const Duration(days: 4)),
        company: companies[1],
        category: categories[1],
      ),
      JobModel(
        id: 4,
        companyId: 3,
        categoryId: 4,
        title: 'UI/UX Product Designer',
        slug: 'ui-ux-product-designer-4',
        description:
            'Craft clean mobile and web interfaces in Figma for local startups and hospitality brands.',
        requirements:
            '• Portfolio demonstrating mobile app or web design\n• Proficiency in Figma components and prototyping\n• Understanding of Material Design guidelines',
        responsibilities:
            '• Create wireframes, user flows, and high-fidelity mockups\n• Conduct usability checks with clients\n• Hand off design tokens to developers',
        location: 'Siem Reap',
        jobType: 'remote',
        experienceLevel: 'junior',
        salaryMin: 450,
        salaryMax: 800,
        vacanciesCount: 1,
        deadline: now.add(const Duration(days: 15)),
        viewsCount: 164,
        isSaved: true,
        createdAt: now.subtract(const Duration(hours: 14)),
        company: companies[2],
        category: categories[3],
      ),
      JobModel(
        id: 5,
        companyId: 3,
        categoryId: 3,
        title: 'Digital Marketing Intern',
        slug: 'digital-marketing-intern-5',
        description:
            'Learn social media campaign planning, content writing, and Facebook/TikTok analytics with our Siem Reap team.',
        requirements:
            '• University student or fresh graduate\n• Creative Khmer & English copywriting\n• Eager to learn digital advertising tools',
        responsibilities:
            '• Assist with social media content calendars\n• Track engagement metrics\n• Support client campaign launches',
        location: 'Siem Reap',
        jobType: 'internship',
        experienceLevel: 'entry',
        salaryMin: 200,
        salaryMax: 300,
        vacanciesCount: 2,
        deadline: now.add(const Duration(days: 21)),
        viewsCount: 95,
        createdAt: now.subtract(const Duration(days: 3)),
        company: companies[2],
        category: categories[2],
      ),
      JobModel(
        id: 6,
        companyId: 4,
        categoryId: 1,
        title: 'IT Support & Network Officer',
        slug: 'it-support-network-officer-6',
        description:
            'Maintain office workstations, LAN/Wi-Fi infrastructure, and warehouse barcode systems in Preah Sihanouk.',
        requirements:
            '• Diploma or Bachelor in IT/Networking\n• Windows, router/switch setup, and troubleshooting skills\n• Able to work onsite in Preah Sihanouk',
        responsibilities:
            '• Troubleshoot hardware and network issues\n• Maintain backups and user accounts\n• Support staff software onboarding',
        location: 'Preah Sihanouk',
        jobType: 'full_time',
        experienceLevel: 'entry',
        salaryMin: 400,
        salaryMax: 600,
        vacanciesCount: 1,
        deadline: now.add(const Duration(days: 12)),
        viewsCount: 118,
        createdAt: now.subtract(const Duration(days: 5)),
        company: companies[3],
        category: categories[0],
      ),
    ];
  }

  static List<ResumeModel> buildInitialResumes() {
    final now = DateTime.now();
    return [
      ResumeModel(
        id: 1,
        userId: 101,
        title: 'Sokha_Chan_Flutter_CV_2026',
        originalName: 'Sokha_Chan_Flutter_CV_2026.pdf',
        mimeType: 'application/pdf',
        fileSize: 428512,
        isDefault: true,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      ResumeModel(
        id: 2,
        userId: 101,
        title: 'Sokha_Chan_Fullstack_Intern_CV',
        originalName: 'Sokha_Chan_Fullstack_Intern_CV.pdf',
        mimeType: 'application/pdf',
        fileSize: 315200,
        isDefault: false,
        createdAt: now.subtract(const Duration(days: 25)),
      ),
    ];
  }

  static List<ApplicationModel> buildInitialApplications(
    List<JobModel> jobs,
    List<ResumeModel> resumes,
  ) {
    final now = DateTime.now();
    return [
      ApplicationModel(
        id: 1,
        jobId: 1,
        userId: 101,
        resumeId: 1,
        coverLetter:
            'Dear MekongTech Hiring Team, I am a final-year Computer Science student with hands-on Flutter and Laravel experience.',
        status: 'shortlisted',
        employerNotes: 'Strong mobile UI portfolio. Scheduling technical call.',
        reviewedAt: now.subtract(const Duration(hours: 18)),
        createdAt: now.subtract(const Duration(days: 1)),
        job: jobs.first,
        resume: resumes.first,
      ),
    ];
  }

  static List<ConversationModel> buildInitialConversations(
    List<JobModel> jobs,
  ) {
    final now = DateTime.now();
    const recruiter = UserModel(
      id: 201,
      name: 'Dara Pich (MekongTech HR)',
      email: 'hr@mekongtech.example.kh',
      role: 'employer',
    );
    return [
      ConversationModel(
        peerUser: recruiter,
        job: jobs.first,
        lastMessage: MessageModel(
          id: 2,
          senderId: 201,
          receiverId: 101,
          jobId: 1,
          body:
              'Hi Sokha! Your application for Junior Flutter Mobile Developer has been shortlisted. Are you available this Thursday at 2:00 PM?',
          createdAt: now.subtract(const Duration(hours: 4)),
        ),
        unreadCount: 1,
      ),
    ];
  }

  static Map<int, List<MessageModel>> buildInitialThreadMessages() {
    final now = DateTime.now();
    return {
      201: [
        MessageModel(
          id: 1,
          senderId: 101,
          receiverId: 201,
          jobId: 1,
          body:
              'Hello MekongTech team, I just submitted my application for the Junior Flutter Mobile Developer position.',
          readAt: now.subtract(const Duration(hours: 5)),
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
        MessageModel(
          id: 2,
          senderId: 201,
          receiverId: 101,
          jobId: 1,
          body:
              'Hi Sokha! Your application for Junior Flutter Mobile Developer has been shortlisted. Are you available this Thursday at 2:00 PM?',
          createdAt: now.subtract(const Duration(hours: 4)),
        ),
      ],
    };
  }

  static List<NotificationModel> buildInitialNotifications() {
    final now = DateTime.now();
    return [
      NotificationModel(
        id: 1,
        userId: 101,
        type: 'application_status',
        title: 'Application Shortlisted!',
        body:
            'MekongTech Solutions shortlisted your application for Junior Flutter Mobile Developer.',
        data: const {'job_id': 1, 'application_id': 1},
        createdAt: now.subtract(const Duration(hours: 18)),
      ),
      NotificationModel(
        id: 2,
        userId: 101,
        type: 'new_message',
        title: 'New message from MekongTech HR',
        body: 'Are you available this Thursday at 2:00 PM?',
        data: const {'peer_user_id': 201},
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
    ];
  }
}
