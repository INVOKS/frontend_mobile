import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_exception.dart';

const String invoksTokenKey = 'invoks_token';
const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

String resolveApiBaseUrl() {
  if (_envBaseUrl.trim().isNotEmpty) {
    return _envBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  }
  if (kIsWeb) {
    final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
    return 'http://$host:5000/api';
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:5000/api';
  }
  return 'http://localhost:5000/api';
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    Future<SharedPreferences> Function()? prefsProvider,
    this.timeout = const Duration(seconds: 15),
    this.multipartTimeout = const Duration(seconds: 30),
    this.onUnauthorized,
  })  : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? resolveApiBaseUrl())
            .trim()
            .replaceFirst(RegExp(r'/+$'), ''),
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  /// Callback global yang dipanggil saat endpoint bertoken mengembalikan 401.
  static FutureOr<void> Function()? globalOnUnauthorized;

  final http.Client _client;
  final String _baseUrl;
  final Future<SharedPreferences> Function() _prefsProvider;
  final Duration timeout;
  final Duration multipartTimeout;
  final FutureOr<void> Function()? onUnauthorized;

  String get baseUrl => _baseUrl;

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
    Duration? timeout,
  }) {
    return _send(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
      timeout: timeout,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
    Duration? timeout,
  }) {
    return _send(
      method: 'POST',
      path: path,
      body: body,
      queryParameters: queryParameters,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
      timeout: timeout,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
    Duration? timeout,
  }) {
    return _send(
      method: 'PUT',
      path: path,
      body: body,
      queryParameters: queryParameters,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
      timeout: timeout,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
    Duration? timeout,
  }) {
    return _send(
      method: 'PATCH',
      path: path,
      body: body,
      queryParameters: queryParameters,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
      timeout: timeout,
    );
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
    Duration? timeout,
  }) {
    return _send(
      method: 'DELETE',
      path: path,
      body: body,
      queryParameters: queryParameters,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
      timeout: timeout,
    );
  }

  Future<dynamic> patchMultipart(
    String path, {
    Map<String, String>? fields,
    List<http.MultipartFile> files = const [],
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
  }) {
    return multipart(
      method: 'PATCH',
      path: path,
      fields: fields,
      files: files,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
    );
  }

  Future<dynamic> multipart({
    required String method,
    required String path,
    Map<String, String>? fields,
    List<http.MultipartFile> files = const [],
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    bool treatUnauthorizedAsSessionExpired = true,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final request = http.MultipartRequest(method, uri);
    final headers = await _buildHeaders(
      hasBody: false,
      requiresAuth: requiresAuth,
    );
    request.headers.addAll(headers);

    if (fields != null && fields.isNotEmpty) {
      request.fields.addAll(fields);
    }
    if (files.isNotEmpty) {
      request.files.addAll(files);
    }

    late final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(multipartTimeout);
      response = await http.Response.fromStream(streamed).timeout(multipartTimeout);
    } on TimeoutException {
      throw const ApiException(
        'Waktu koneksi habis. Periksa jaringan Anda dan coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Gagal menghubungi server. Periksa koneksi jaringan Anda.',
      );
    }

    return _parseResponse(
      response,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
    );
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');

    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final encodedParams = <String, String>{};
    for (final entry in queryParameters.entries) {
      if (entry.value != null) {
        encodedParams[entry.key] = entry.value.toString();
      }
    }

    if (encodedParams.isEmpty) {
      return uri;
    }

    return uri.replace(queryParameters: encodedParams);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool hasBody,
    required bool requiresAuth,
    Map<String, String>? extraHeaders,
  }) async {
    String? token;
    if (requiresAuth) {
      final prefs = await _prefsProvider();
      token = prefs.getString(invoksTokenKey);
    }

    return <String, String>{
      'Accept': 'application/json',
      if (hasBody) 'Content-Type': 'application/json',
      if (requiresAuth && token != null && token.trim().isNotEmpty)
        'Authorization': 'Bearer ${token.trim()}',
      if (extraHeaders != null) ...extraHeaders,
    };
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? extraHeaders,
    required bool requiresAuth,
    required bool treatUnauthorizedAsSessionExpired,
    Duration? timeout,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final hasBody = body != null;
    final headers = await _buildHeaders(
      hasBody: hasBody,
      requiresAuth: requiresAuth,
      extraHeaders: extraHeaders,
    );
    final encodedBody = hasBody ? jsonEncode(body) : null;
    final effectiveTimeout = timeout ?? this.timeout;

    late final http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(effectiveTimeout);
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        default:
          throw ApiException('Metode HTTP tidak didukung: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        'Waktu koneksi habis. Periksa jaringan Anda dan coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Gagal menghubungi server. Periksa koneksi jaringan Anda.',
      );
    }

    return _parseResponse(
      response,
      requiresAuth: requiresAuth,
      treatUnauthorizedAsSessionExpired: treatUnauthorizedAsSessionExpired,
    );
  }

  Future<dynamic> _parseResponse(
    http.Response response, {
    required bool requiresAuth,
    required bool treatUnauthorizedAsSessionExpired,
  }) async {
    final rawBody = utf8.decode(response.bodyBytes);
    dynamic decoded;

    if (rawBody.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(rawBody);
      } catch (_) {
        if (response.statusCode >= 500) {
          throw ApiException(
            'Terjadi kesalahan pada server. Silakan coba lagi nanti.',
            statusCode: response.statusCode,
          );
        }
        throw ApiException(
          'Respons server tidak valid.',
          statusCode: response.statusCode,
        );
      }
    }

    final map = decoded is Map<String, dynamic> ? decoded : null;
    final backendMessage = map?['message'] is String
        ? (map!['message'] as String).trim()
        : null;
    final backendErrors = map?['errors'] is Map<String, dynamic>
        ? map!['errors'] as Map<String, dynamic>
        : null;

    if (response.statusCode == 401) {
      if (requiresAuth && treatUnauthorizedAsSessionExpired) {
        final handler = onUnauthorized ?? globalOnUnauthorized;
        if (handler != null) {
          await handler();
        }
      }
      throw ApiException(
        (backendMessage != null && backendMessage.isNotEmpty)
            ? backendMessage
            : 'Sesi Anda telah berakhir. Silakan login kembali.',
        statusCode: 401,
        errors: backendErrors,
      );
    }

    final isFailure = response.statusCode >= 400 ||
        (map != null && map['success'] == false);

    if (isFailure) {
      final fallbackMessage = response.statusCode >= 500
          ? 'Terjadi kesalahan pada server. Silakan coba lagi nanti.'
          : 'Permintaan gagal diproses.';
      throw ApiException(
        (backendMessage != null && backendMessage.isNotEmpty)
            ? backendMessage
            : fallbackMessage,
        statusCode: response.statusCode,
        errors: backendErrors,
      );
    }

    if (map != null && map.containsKey('data')) {
      return map['data'];
    }
    return decoded;
  }
}
