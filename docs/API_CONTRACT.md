# JobConnect Cambodia — MySQL Schema & Laravel REST API Contract

This document defines the exact contract between the **Laravel Backend + MySQL** and the **Flutter Job Seeker Mobile App** (`job_finder_app`). Follow these exact table names, column names, enum values, endpoint paths, and JSON shapes so both sides integrate without mismatches.

---

## 1. Base URL & Headers

| Environment | Base URL |
|---|---|
| Android Emulator -> XAMPP / `php artisan serve` | `http://10.0.2.2:8000/api/v1` |
| Windows / Web / Desktop | `http://127.0.0.1:8000/api/v1` |
| Physical Phone (same Wi-Fi) | `http://<YOUR_PC_LAN_IP>:8000/api/v1` |

> Tip: Run Laravel locally with `php artisan serve --host=0.0.0.0 --port=8000` so both Android Emulator (`10.0.2.2:8000`) and physical devices can connect.

### Standard Request Headers
```http
Accept: application/json
Content-Type: application/json
Authorization: Bearer <sanctum_token>   # required on protected endpoints
```
For file uploads (`POST /profile/avatar`, `POST /resumes`, `POST /jobs/{id}/apply` with new file):
```http
Accept: application/json
Content-Type: multipart/form-data
Authorization: Bearer <sanctum_token>
```

### Standard JSON Response Envelope
Success:
```json
{
  "success": true,
  "message": "Optional human-readable message",
  "data": {}
}
```
Paginated List:
```json
{
  "success": true,
  "data": [],
  "meta": {
    "current_page": 1,
    "last_page": 3,
    "per_page": 15,
    "total": 42
  }
}
```
Error (`401`, `403`, `404`, `422`, `500`):
```json
{
  "success": false,
  "message": "The given data was invalid.",
  "errors": {
    "email": ["The email has already been taken."]
  }
}
```

---

## 2. MySQL Database Schema (11 Tables)

Database: `jobconnect_cambodia` (`utf8mb4_unicode_ci`)

### 2.1 `users`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `name` VARCHAR(120)
- `email` VARCHAR(191) UNIQUE
- `password` VARCHAR(255) *(bcrypt/argon2 hashed)*
- `role` ENUM(`job_seeker`, `employer`, `admin`) DEFAULT `job_seeker`
- `phone` VARCHAR(30) NULLABLE
- `avatar_url` VARCHAR(255) NULLABLE
- `is_active` BOOLEAN DEFAULT TRUE
- `email_verified_at` TIMESTAMP NULLABLE
- `remember_token` VARCHAR(100) NULLABLE
- `created_at`, `updated_at` TIMESTAMPS

### 2.2 `job_seeker_profiles`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `user_id` BIGINT UNSIGNED UNIQUE FK -> `users.id` ON DELETE CASCADE
- `phone` VARCHAR(30) NULLABLE
- `share_phone`, `share_telegram` BOOLEAN DEFAULT FALSE
- `headline` VARCHAR(255) NULLABLE
- `bio` TEXT NULLABLE
- `gender` VARCHAR(30) NULLABLE
- `birth_year` SMALLINT UNSIGNED NULLABLE *(directory returns derived age only)*
- `location` VARCHAR(255) NULLABLE *(e.g. `Phnom Penh`, `Siem Reap`, `Battambang`)*
- `education` VARCHAR(255) NULLABLE
- `experience_years` TINYINT UNSIGNED DEFAULT 0
- `skills` JSON NULLABLE *(array of strings, e.g. `["Flutter", "Laravel", "MySQL"]`)*
- `work_experience`, `certificates`, `languages`, `preferred_categories` JSON NULLABLE
- `availability`, `employment_type`, `telegram` VARCHAR NULLABLE
- `expected_salary_min`, `expected_salary_max` INT UNSIGNED NULLABLE *(USD/month; the legacy `expected_salary` field remains for compatibility)*
- `avatar_path` VARCHAR NULLABLE *(private storage path; only its public image URL is returned)*
- `created_at`, `updated_at` TIMESTAMPS

### 2.3 `companies`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `user_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `name` VARCHAR(160)
- `slug` VARCHAR(191) UNIQUE
- `logo_url` VARCHAR(255) NULLABLE
- `industry` VARCHAR(120) NULLABLE
- `company_size` VARCHAR(60) NULLABLE *(e.g. `11-50`, `51-200`)*
- `location` VARCHAR(120) NULLABLE
- `website` VARCHAR(255) NULLABLE
- `email` VARCHAR(191) NULLABLE
- `phone` VARCHAR(30) NULLABLE
- `description` TEXT NULLABLE
- `is_verified` BOOLEAN DEFAULT FALSE
- `created_at`, `updated_at` TIMESTAMPS

### 2.4 `categories`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `name` VARCHAR(120)
- `slug` VARCHAR(150) UNIQUE
- `icon` VARCHAR(60) NULLABLE
- `is_active` BOOLEAN DEFAULT TRUE
- `created_at`, `updated_at` TIMESTAMPS

### 2.5 `jobs`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `company_id` BIGINT UNSIGNED FK -> `companies.id` ON DELETE CASCADE
- `category_id` BIGINT UNSIGNED FK -> `categories.id` ON DELETE RESTRICT
- `title` VARCHAR(180)
- `slug` VARCHAR(210) UNIQUE
- `description` LONGTEXT
- `requirements` LONGTEXT NULLABLE
- `responsibilities` LONGTEXT NULLABLE
- `location` VARCHAR(120) *(Cambodia province/city or `Remote`)*
- `job_type` ENUM(`full_time`, `part_time`, `internship`, `contract`, `remote`) DEFAULT `full_time`
- `experience_level` ENUM(`entry`, `junior`, `mid`, `senior`) DEFAULT `junior`
- `salary_min` INT UNSIGNED NULLABLE
- `salary_max` INT UNSIGNED NULLABLE
- `salary_type` ENUM(`fixed`, `range`, `negotiable`, `competitive`) NULLABLE *(fixed salaries store the same amount in both bounds; open salary types leave both bounds NULL)*
- `currency` CHAR(3) DEFAULT `USD`
- `vacancies_count` SMALLINT UNSIGNED DEFAULT 1
- `posting_date` DATE NULLABLE
- `deadline` DATE NULLABLE (inclusive expiration date)
- `status` ENUM(`draft`, `published`, `closed`, `rejected`) DEFAULT `published`. Flutter submits drafts for review. The API reports a published job outside its posting dates as `scheduled` or `expired`.
- `views_count` INT UNSIGNED DEFAULT 0
- `created_at`, `updated_at` TIMESTAMPS
- Indexes: `(status, category_id, location)`, `FULLTEXT(title, description)` or `INDEX(title)`

### 2.6 `resumes`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `user_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `title` VARCHAR(160)
- `file_path` VARCHAR(255) *(stored in private disk `storage/app/private/resumes`, NOT public)*
- `original_name` VARCHAR(255)
- `mime_type` VARCHAR(100)
- `file_size` INT UNSIGNED *(bytes)*
- `is_default` BOOLEAN DEFAULT FALSE
- `created_at`, `updated_at` TIMESTAMPS

### 2.7 `applications`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `job_id` BIGINT UNSIGNED FK -> `jobs.id` ON DELETE CASCADE
- `user_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `resume_id` BIGINT UNSIGNED NULLABLE FK -> `resumes.id` ON DELETE SET NULL
- `cover_letter` TEXT NULLABLE
- `status` ENUM(`pending`, `reviewing`, `shortlisted`, `interview`, `accepted`, `rejected`, `withdrawn`) DEFAULT `pending`
- `employer_notes` TEXT NULLABLE
- `reviewed_at` TIMESTAMP NULLABLE
- `created_at`, `updated_at` TIMESTAMPS
- Unique key: `UNIQUE(job_id, user_id)`

### 2.8 `saved_jobs`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `user_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `job_id` BIGINT UNSIGNED FK -> `jobs.id` ON DELETE CASCADE
- `created_at`, `updated_at` TIMESTAMPS
- Unique key: `UNIQUE(user_id, job_id)`

### 2.9 `messages`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `sender_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `receiver_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `job_id` BIGINT UNSIGNED NULLABLE FK -> `jobs.id` ON DELETE SET NULL
- `body` TEXT
- `read_at` TIMESTAMP NULLABLE
- `created_at`, `updated_at` TIMESTAMPS

### 2.10 `notifications`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `user_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `type` VARCHAR(60) *(e.g. `application_status`, `new_message`, `job_alert`)*
- `title` VARCHAR(180)
- `body` TEXT
- `data` JSON NULLABLE
- `read_at` TIMESTAMP NULLABLE
- `created_at`, `updated_at` TIMESTAMPS

### 2.11 `reports`
- `id` BIGINT UNSIGNED PK AUTO_INCREMENT
- `reporter_id` BIGINT UNSIGNED FK -> `users.id` ON DELETE CASCADE
- `reportable_type` ENUM(`job`, `company`, `user`)
- `reportable_id` BIGINT UNSIGNED
- `reason` VARCHAR(160)
- `details` TEXT NULLABLE
- `status` ENUM(`pending`, `reviewing`, `resolved`, `dismissed`) DEFAULT `pending`
- `admin_notes` TEXT NULLABLE
- `resolved_by` BIGINT UNSIGNED NULLABLE FK -> `users.id` ON DELETE SET NULL
- `created_at`, `updated_at` TIMESTAMPS

---

## 3. REST API Endpoints

### 3.1 Authentication (`/api/v1/auth`)
| Method | Endpoint | Auth | Body / Params | Response `data` |
|---|---|---|---|---|
| `POST` | `/auth/register` | Public | `name`, `email`, `password`, `password_confirmation`, `role` (`job_seeker` or `employer`), `phone?`, `company_name?` | `{ user, token }` |
| `POST` | `/auth/login` | Public | `email`, `password` | `{ user, token }` |
| `POST` | `/auth/forgot-password` | Public | `email` | Same acknowledgement for known and unknown accounts |
| `POST` | `/auth/reset-password` | Public | `email`, `token` (64 hexadecimal characters from the latest email), `password`, `password_confirmation` | Revokes existing access tokens on success |
| `POST` | `/auth/logout` | Bearer | — | `null` |
| `GET` | `/auth/me` | Bearer | — | `{ user, profile }` |

In local development with `MAIL_MAILER=mailpit`, the forgot-password response includes `"delivery": "mailpit"` for all valid addresses. The debug app uses this to show the [local test inbox](http://127.0.0.1:8025/). If Mailpit is offline, the server returns HTTP 503 before issuing a code. The API never returns a reset code.

> Security: public registration accepts only `job_seeker` and `employer`; it never accepts `admin`. A job seeker account and its initially empty profile row are created together in one database transaction.

### 3.2 Public Discovery (`/api/v1`)
| Method | Endpoint | Auth | Query Params | Response `data` |
|---|---|---|---|---|
| `GET` | `/categories` | Public | — | List of `{ id, name, slug, icon, jobs_count }` |
| `GET` | `/jobs` | Optional Bearer | `q`, `category_id`, `location`, `job_type`, `experience_level`, `salary_min`, `salary_max`, `page`, `per_page` | Paginated list of `Job` with nested `company`, `category`, `is_saved`, `has_applied` |
| `GET` | `/jobs/{id}` | Optional Bearer | — | Single `Job` with `company`, `category`, `is_saved`, `has_applied`, `application_status` |
| `GET` | `/companies/{id}` | Public | — | `Company` details + active published jobs |

### 3.2.1 Candidate Directory (`/api/v1/talents`) — Bearer (active account roles)
| Method | Endpoint | Auth | Query Params | Response `data` |
|---|---|---|---|---|
| `GET` | `/talents` | Bearer (`job_seeker`, `employer`, or `admin`) | `search?`, `province?`, `skill?`, `salary_min?`, `salary_max?`, `experience_min?`, `experience_max?`, `sort?`, `page?` | Paginated active job seeker profiles; `profile` may be `null` while a seeker completes their profile |
| `GET` | `/talents/{id}` | Bearer (`job_seeker`, `employer`, or `admin`) | — | One active job seeker profile; `profile` may be `null` |
| `GET` | `/saved-talents` | Bearer (`employer`, `admin`) | `page?` | Paginated saved profiles |
| `POST` | `/saved-talents` | Bearer (`employer`, `admin`) | `candidate_id` | Saves any active job seeker, including incomplete profiles |
| `DELETE` | `/saved-talents/{candidateId}` | Bearer (`employer`, `admin`) | — | Removes the saved profile |

The directory returns every active job seeker by default. Registration creates the account and its initially empty seeker profile in the same database transaction. Both directory lists and saved candidate lists omit phone numbers, Telegram usernames and birth years. The Flutter app refreshes visible directory pages every 30 seconds and supports pull-to-refresh.

Only the individual `GET /talents/{id}` response includes `data.contact.phone` or `data.contact.telegram` when the candidate explicitly shares that method with signed-in members. Without a shared method, the corresponding button opens an editable request in JobConnect chat. Contact now opens a blank chat. Neither action sends a message automatically.

### 3.3 Job Seeker Profile (`/api/v1/seeker/profile`) — Bearer (`role:job_seeker`)
| Method | Endpoint | Body / Multipart | Response `data` |
|---|---|---|---|
| `GET` | `/seeker/profile` | — | `{ user, profile }` |
| `PUT` | `/seeker/profile` | `name`, `phone`, `share_phone`, `headline`, `bio`, `gender`, `birth_year`, `location`, `education`, `experience_years`, `skills[]`, `preferred_categories[]`, `telegram`, `share_telegram`, `expected_salary_min`, `expected_salary_max`, `work_experience[]`, `certificates[]`, `languages[]`, `availability`, `employment_type` | `{ user, profile }` |
| `POST` | `/seeker/profile/avatar` | Multipart field `avatar` (`jpg,jpeg,png`, max `2MB`) | `{ user, profile }` |

### 3.4 Resumes / CVs (`/api/v1/resumes`) — Bearer (`role:job_seeker`)
| Method | Endpoint | Body / Multipart | Response `data` |
|---|---|---|---|
| `GET` | `/resumes` | — | List of user's `Resume` records |
| `POST` | `/resumes` | Multipart: `title`, `file` (`pdf,doc,docx`, max `5MB`), `is_default?` | Created `Resume` |
| `PATCH` | `/resumes/{id}/default` | — | Updated `Resume` |
| `GET` | `/resumes/{id}/download` | — | Authorized file download (owner, applied job's employer, or admin only) |
| `DELETE` | `/resumes/{id}` | — | `null` |

### 3.5 Saved Jobs (`/api/v1/saved-jobs`) — Bearer (`role:job_seeker`)
| Method | Endpoint | Body | Response `data` |
|---|---|---|---|
| `GET` | `/saved-jobs` | — | Paginated list of saved `Job` items |
| `POST` | `/saved-jobs/{jobId}` | — | `{ saved: true }` (or toggle) |
| `DELETE` | `/saved-jobs/{jobId}` | — | `{ saved: false }` |

### 3.6 Applications (`/api/v1/applications`) — Bearer (`role:job_seeker`)
| Method | Endpoint | Body | Response `data` |
|---|---|---|---|
| `GET` | `/applications` | Query `status?` | Paginated list of `Application` with nested `job`, `company`, `resume` |
| `POST` | `/jobs/{jobId}/apply` | `resume_id`, `cover_letter?` | Created `Application` |
| `GET` | `/applications/{id}` | — | Single `Application` details + timeline status |
| `PATCH` | `/applications/{id}/withdraw` | — | Updated `Application` (`status: "withdrawn"`) |

### 3.7 Messages, Notifications & Reports — Bearer
| Method | Endpoint | Body / Params | Response `data` |
|---|---|---|---|
| `GET` | `/messages/conversations` | — | List of conversation summaries (`peer_user`, `job`, `last_message`, `unread_count`) |
| `GET` | `/messages/{peerUserId}` | Query `job_id?` | List of `Message` items (and marks incoming as read) |
| `POST` | `/messages` | `receiver_id`, `job_id?`, `body` | Created `Message` |
| `GET` | `/notifications` | — | List of `Notification` + `unread_count` |
| `PATCH` | `/notifications/{id}/read` | — | Updated `Notification` |
| `PATCH` | `/notifications/read-all` | — | `null` |
| `POST` | `/reports` | `reportable_type` (`job`/`company`/`user`), `reportable_id`, `reason`, `details?` | Created `Report` |

---

### 3.8 Employer job posts and applicants

Employer accounts use `GET /employer/jobs` for their own postings, including `applications_count`. The create and edit forms send `posting_date` and `deadline` in `YYYY-MM-DD` format to `POST /employer/jobs` or `PUT /employer/jobs/{id}`. Both dates are inclusive in Cambodia. The API rejects applications outside this period with HTTP 422. Existing listings without a deadline remain open while published.

`GET /employer/applications?page=1` returns the company's applications, newest first. Pass `job_id` to select one posting. Each item includes `job`, `user` with `seeker_profile`, `resume`, `cover_letter`, `created_at` and `status`. Continue until `current_page` reaches `last_page`. Fetch the attached CV using the authenticated `GET /resumes/{id}/download` endpoint.

## 4. Sample `Job` JSON Object

```json
{
  "id": 12,
  "title": "Junior Flutter Mobile Developer",
  "slug": "junior-flutter-mobile-developer-12",
  "description": "Build and maintain cross-platform mobile apps for our fintech platform.",
  "requirements": "1+ year experience with Flutter & Dart, REST API integration, Git.",
  "responsibilities": "Develop UI screens, integrate APIs, collaborate with backend team.",
  "location": "Phnom Penh",
  "job_type": "full_time",
  "experience_level": "junior",
  "salary_min": 500,
  "salary_max": 900,
  "salary_type": "range",
  "currency": "USD",
  "vacancies_count": 2,
  "posting_date": "2027-01-01",
  "deadline": "2027-01-31",
  "status": "published",
  "views_count": 148,
  "is_saved": false,
  "has_applied": false,
  "application_status": null,
  "created_at": "2026-12-10T08:00:00Z",
  "category": {
    "id": 1,
    "name": "Information Technology",
    "slug": "information-technology",
    "icon": "code"
  },
  "company": {
    "id": 4,
    "name": "KhmerPay Digital Co., Ltd.",
    "slug": "khmerpay-digital",
    "logo_url": null,
    "industry": "FinTech",
    "location": "Phnom Penh",
    "is_verified": true
  }
}
```
