import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  String? _token;
  String get baseUrl => ApiConfig.baseUrl;

  void setToken(String? token) => _token = token;

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonBody) headers['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) headers['Authorization'] = 'Bearer $_token';
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalized');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query.map((k, v) => MapEntry(k, '$v')));
  }

  Future<dynamic> getJson(String path, {Map<String, dynamic>? query}) async {
    final response = await http.get(_uri(path, query), headers: _headers());
    return _handleResponse(response);
  }

  Future<dynamic> postJson(String path, Map<String, dynamic> body) async {
    final response = await http.post(_uri(path), headers: _headers(jsonBody: true), body: jsonEncode(body));
    return _handleResponse(response);
  }

  Future<dynamic> postEmpty(String path) async {
    final response = await http.post(_uri(path), headers: _headers());
    return _handleResponse(response);
  }

  Future<void> delete(String path) async {
    final response = await http.delete(_uri(path), headers: _headers());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_extractErrorMessage(response), statusCode: response.statusCode);
    }
  }

  Future<dynamic> putJson(String path, Map<String, dynamic> body) async {
    final response = await http.put(
      _uri(path),
      headers: _headers(jsonBody: true),
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<dynamic> patchJson(String path, Map<String, dynamic> body) async {
    final response = await http.patch(
      _uri(path),
      headers: _headers(jsonBody: true),
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    throw ApiException(_extractErrorMessage(response), statusCode: response.statusCode);
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['errors'] != null) {
          final errors = decoded['errors'];
          if (errors is List) return errors.join('\n');
          if (errors is Map) {
            return errors.values.expand((v) => v is List ? v : [v]).join('\n');
          }
          return errors.toString();
        }
        if (decoded['message'] != null) return decoded['message'].toString();
        if (decoded['title'] != null) return decoded['title'].toString();
      }
    } catch (_) {}
    return 'Request failed (${response.statusCode}).';
  }
}
