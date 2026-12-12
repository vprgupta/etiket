import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import 'package:shared_models/shared_models.dart';
import 'api_config.dart';
import 'api_exception.dart';
import 'session_controller.dart';

class ApiClient {
  final String baseUrl;
  final SessionController sessionController;
  final http.Client _http;

  ApiClient({
    String? baseUrl,
    required this.sessionController,
    http.Client? httpClient,
  })  : baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _http = httpClient ?? http.Client();

  Map<String, String> _headers({bool includeAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = sessionController.accessToken;
    if (includeAuth && token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl/api/v1$normalized')
        .replace(queryParameters: query);
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _send('GET', path, query: query, auth: auth);

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? query,
    bool auth = true,
  }) =>
      _send('POST', path, body: body, query: query, auth: auth);

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool auth = true,
  }) =>
      _send('PATCH', path, body: body, auth: auth);

  Future<dynamic> delete(
    String path, {
    bool auth = true,
  }) =>
      _send('DELETE', path, auth: auth);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool auth = true,
    bool retried = false,
  }) async {
    final uri = _uri(path, query);
    final headers = _headers(includeAuth: auth);
    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      response = switch (method) {
        'GET' => await _http.get(uri, headers: headers),
        'POST' => await _http.post(uri, headers: headers, body: encodedBody),
        'PATCH' => await _http.patch(uri, headers: headers, body: encodedBody),
        'DELETE' => await _http.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported HTTP method $method'),
      };
    } catch (e, st) {
      dev.log(
        'Network failure on $method $uri',
        name: 'RideSeatApiClient',
        error: e,
        stackTrace: st,
      );
      throw const ApiException(
        statusCode: 0,
        message: 'Unable to reach RideSeat server right now.',
        code: 'network_error',
      );
    }

    if (response.statusCode == 401 &&
        auth &&
        !retried &&
        sessionController.refreshToken != null) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _send(
          method,
          path,
          body: body,
          query: query,
          auth: auth,
          retried: true,
        );
      }
      sessionController.clear();
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    String message = 'Request failed (${response.statusCode})';
    String? code;
    dynamic details;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final detail = decoded['detail'];
          if (detail is String) {
            message = detail;
          } else if (detail is Map<String, dynamic>) {
            message = detail['message']?.toString() ?? message;
            code = detail['code']?.toString();
            details = detail;
          } else if (decoded['message'] is String) {
            message = decoded['message'] as String;
          }
        }
      } catch (_) {}
    }

    dev.log(
      'HTTP ${response.statusCode} on $method $uri: ${response.body}',
      name: 'RideSeatApiClient',
    );
    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      code: code,
      details: details,
    );
  }

  Future<bool> _tryRefresh() async {
    final refreshToken = sessionController.refreshToken;
    if (refreshToken == null) return false;
    try {
      final response = await _http.post(
        _uri('/auth/refresh'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({'refresh_token': refreshToken}),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        sessionController.setSession(AuthSession.fromJson(json));
        return true;
      }
    } catch (_) {}
    return false;
  }
}
