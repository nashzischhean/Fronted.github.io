import '../../core/network/api_client.dart';
import '../models/talent_model.dart';

class TalentRepository {
  TalentRepository(this._api);

  final ApiClient _api;

  Future<TalentCandidatePage> fetchCandidates(TalentFilterQuery filter) async {
    final response = await _api.get('/talents', query: filter.toQuery());
    return _parseCandidates(response);
  }

  Future<TalentCandidateModel> fetchCandidate(int candidateId) async {
    final response = await _api.get('/talents/$candidateId');
    final raw = response['data'];
    if (raw is! Map) {
      throw ApiException(
        message: 'The server returned an invalid candidate profile.',
      );
    }
    return TalentCandidateModel.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<TalentCandidatePage> fetchSavedCandidates({int page = 1}) async {
    final response = await _api.get('/saved-talents', query: {'page': page});
    return _parseCandidates(response);
  }

  Future<bool> toggleSavedCandidate(
    int candidateId, {
    required bool currentlySaved,
  }) async {
    if (currentlySaved) {
      await _api.delete('/saved-talents/$candidateId');
      return false;
    }
    await _api.post('/saved-talents', body: {'candidate_id': candidateId});
    return true;
  }

  TalentCandidatePage _parseCandidates(Map<String, dynamic> response) {
    final raw = response['data'];
    if (raw is! List) {
      throw ApiException(
        message: 'The server returned an invalid talent list.',
      );
    }
    return TalentCandidatePage(
      candidates: raw
          .whereType<Map>()
          .map(
            (candidate) => TalentCandidateModel.fromJson(
              Map<String, dynamic>.from(candidate),
            ),
          )
          .toList(),
      currentPage: int.tryParse('${response['current_page']}') ?? 1,
      lastPage: int.tryParse('${response['last_page']}') ?? 1,
    );
  }
}
