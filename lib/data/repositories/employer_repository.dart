import '../../core/network/api_client.dart';
import '../models/application_model.dart';
import '../models/job_model.dart';
import '../models/json_parsers.dart';

typedef ApplicantPage = ({
  List<ApplicationModel> items,
  int? nextPage,
  int total,
});

/// Employer-only endpoints exposed by the Laravel API.
class EmployerRepository {
  EmployerRepository(this._api);

  final ApiClient _api;

  Future<ApplicantPage> fetchApplicants({int? jobId, int page = 1}) async {
    final response = await _api.get(
      '/employer/applications',
      query: {'job_id': jobId, 'page': page},
    );
    final data = response['data'];
    if (data is! List) {
      throw ApiException(message: 'Could not load applicants.');
    }
    final current = JsonParsers.parseInt(
      response['current_page'],
      fallback: page,
    );
    final last = JsonParsers.parseInt(response['last_page'], fallback: current);
    return (
      items: data
          .whereType<Map<String, dynamic>>()
          .map(ApplicationModel.fromJson)
          .toList(),
      nextPage: current < last ? current + 1 : null,
      total: JsonParsers.parseInt(response['total'], fallback: data.length),
    );
  }

  Future<List<JobModel>> fetchJobs() async {
    final response = await _api.get('/employer/jobs');
    final raw = response['data'];
    final items = raw is Map ? raw['data'] : raw;
    if (items is! List) {
      throw ApiException(
        message: 'The server returned an invalid jobs response.',
      );
    }
    return items
        .whereType<Map>()
        .map((item) => JobModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<JobModel> createJob(Map<String, dynamic> fields) async {
    final response = await _api.post('/employer/jobs', body: fields);
    final raw = response['data'];
    if (raw is! Map) {
      throw ApiException(
        message: 'The server returned an invalid job response.',
      );
    }
    return JobModel.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<JobModel> updateJob(int jobId, Map<String, dynamic> fields) async {
    final response = await _api.put('/employer/jobs/$jobId', body: fields);
    final raw = response['data'];
    if (raw is! Map) {
      throw ApiException(
        message: 'The server returned an invalid job response.',
      );
    }
    return JobModel.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<String> updateJobStatus(int jobId, String status) async {
    final response = await _api.patch(
      '/employer/jobs/$jobId/status',
      body: {'status': status},
    );
    final data = response['data'];
    return data is Map ? data['status']?.toString() ?? status : status;
  }

  Future<void> deleteJob(int jobId) async {
    await _api.delete('/employer/jobs/$jobId');
  }
}
