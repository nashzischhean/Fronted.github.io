import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../../l10n/app_localizations.dart';

/// Represents an HTTP or validation error returned by the Laravel REST API.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  /// Returns the most specific user-facing message, preferring validation errors.
  String get friendlyMessage {
    if (fieldErrors.isNotEmpty) {
      final firstErrors = fieldErrors.values.first;
      if (firstErrors.isNotEmpty) {
        return AppLocalizations.translate(firstErrors.first);
      }
    }
    return AppLocalizations.translate(message);
  }

  @override
  String toString() => 'ApiException($statusCode): $friendlyMessage';
}

/// Thin HTTP client tailored to the Laravel Sanctum JSON envelope.
class ApiClient {
  ApiClient({required String baseUrl, http.Client? httpClient})
    : _baseUrl = _normalizeBaseUrl(baseUrl),
      _client = httpClient ?? http.Client();

  String _baseUrl;
  String? _token;
  final http.Client _client;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String baseUrl) {
    _baseUrl = _normalizeBaseUrl(baseUrl);
  }

  void setToken(String? token) {
    _token = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        filtered[key] = value.toString();
      }
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Map<String, String> _headers({bool includeJsonContentType = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': AppLocalizations.language.value,
    };
    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    return _send(
      () => _client.get(
        _buildUri(path, query),
        headers: _headers(includeJsonContentType: false),
      ),
    );
  }

  Future<Uint8List> getBytes(String path) async {
    try {
      final response = await _client
          .get(
            _buildUri(path),
            headers: _headers(includeJsonContentType: false),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _decodeResponse(response);
      }

      if (response.headers['content-type']?.contains('application/json') ??
          false) {
        _decodeResponse(response);
        throw ApiException(message: 'The server did not return a file.');
      }
      if (response.bodyBytes.isEmpty) {
        throw ApiException(message: 'The downloaded file is empty.');
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw ApiException(
        message:
            'Request timed out. Verify your Laravel server URL ($_baseUrl).',
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(message: 'Cannot reach server at $_baseUrl ($error)');
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.post(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.put(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.patch(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _send(
      () => _client.delete(
        _buildUri(path),
        headers: _headers(includeJsonContentType: false),
      ),
    );
  }

  /// Sends a multipart/form-data request for CV or avatar uploads.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fileField,
    required String filename,
    String? filePath,
    Uint8List? bytes,
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest('POST', _buildUri(path));
    request.headers.addAll(_headers(includeJsonContentType: false));
    request.fields.addAll(fields);

    if (bytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(fileField, bytes, filename: filename),
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          filename: filename,
        ),
      );
    } else {
      throw ApiException(message: 'No file selected for upload.');
    }

    try {
      final streamed = await _client
          .send(request)
          .timeout(ApiConfig.requestTimeout);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on TimeoutException {
      throw ApiException(
        message: 'Upload timed out. Check that the Laravel server is running.',
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(message: 'Network error: $error');
    }
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(ApiConfig.requestTimeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw ApiException(
        message:
            'Request timed out. Verify your Laravel server URL ($_baseUrl).',
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(message: 'Cannot reach server at $_baseUrl ($error)');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        // Non-JSON HTML error page from server
      }
    }

    final isSuccessCode =
        response.statusCode >= 200 && response.statusCode < 300;
    final envelopeSuccess = _parseSuccessFlag(decoded['success']);

    if (isSuccessCode && envelopeSuccess != false) {
      return decoded;
    }

    final rawErrors = decoded['errors'];
    final parsedErrors = <String, List<String>>{};
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        if (value is List) {
          parsedErrors[key.toString()] = value
              .map((e) => e.toString())
              .toList();
        } else if (value != null) {
          parsedErrors[key.toString()] = [value.toString()];
        }
      });
    }

    final message = (decoded['message'] as String?)?.trim();
    throw ApiException(
      message: (message != null && message.isNotEmpty)
          ? message
          : 'Server returned status ${response.statusCode}',
      statusCode: response.statusCode,
      fieldErrors: parsedErrors,
    );
  }

  bool? _parseSuccessFlag(Object? value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'true':
        case '1':
          return true;
        case 'false':
        case '0':
          return false;
        default:
          throw ApiException(
            message: 'The server returned an invalid success indicator.',
          );
      }
    }
    throw ApiException(
      message: 'The server returned an invalid success indicator.',
    );
  }
}
