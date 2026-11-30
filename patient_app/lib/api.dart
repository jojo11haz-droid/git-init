import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/// Where the Between backend lives.
/// - Optional override at build time:
///     flutter build ios --dart-define=API_BASE=http://localhost:3000   (local dev)
/// - Web build with no override: talk to whatever origin served the page, so
///   the hosted web app (served by the same server at /app) just works with no
///   URL baked in.
/// - Native build (iPhone/Android) with no override: the live production site.
const _apiBaseDefine = String.fromEnvironment('API_BASE', defaultValue: '');

/// Production backend for shipped mobile builds (App Store / Play Store).
const _prodApiBase = 'https://betweenpsych.com';

Uri resolveApiUri(String path) {
  if (_apiBaseDefine.isNotEmpty) return Uri.parse('$_apiBaseDefine$path');
  if (kIsWeb) return Uri.base.resolve(path); // same origin as the served page
  return Uri.parse('$_prodApiBase$path');
}

class ApiException implements Exception {
  ApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

/// Thin client for the patient scope of the Between API. Every call is either
/// unauthenticated (login / accept-invite) or carries the patient's own
/// Bearer token — there is no call in this file that can return another
/// patient's data.
class ApiClient {
  String? token;

  /// A professional's session (the website's sign-in, sent as a header since
  /// the app keeps no browser cookie). Only set by ProState.
  String? session;

  /// The site owner previewing another field from the professional side
  /// (X-Btw-Field). The server honours it for the owner's account only.
  String? field;

  /// The app's current language code ('en' or 'fr'), read on every call. In
  /// French the server is told so (X-Btw-Lang) and answers errors in French.
  String Function()? langOf;
  bool get _fr => langOf?.call() == 'fr';

  Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (session != null) 'X-Btw-Session': session!,
        if (session != null && field != null) 'X-Btw-Field': field!,
        'X-Btw-Client': 'app',
        if (_fr) 'X-Btw-Lang': 'fr',
      };

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = resolveApiUri(path);
    final request = http.Request(method, uri);
    request.headers.addAll(_headers(json: body != null));
    if (body != null) request.body = jsonEncode(body);

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }
    if (response.statusCode >= 400) {
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : (_fr
              ? 'Un problème est survenu (${response.statusCode}). Veuillez réessayer.'
              : 'Something went wrong (${response.statusCode}). Please try again.');
      throw ApiException(response.statusCode, message);
    }
    return data;
  }

  Future<dynamic> get(String path) => _send('GET', path);

  /// Authenticated GET returning raw bytes (e.g. the patient's own photo).
  Future<Uint8List> getBytes(String path) async {
    final response = await http
        .get(resolveApiUri(path), headers: _headers())
        .timeout(const Duration(seconds: 30));
    if (response.statusCode >= 400) {
      throw ApiException(
          response.statusCode,
          _fr
              ? 'Chargement impossible (${response.statusCode}).'
              : 'Could not load (${response.statusCode}).');
    }
    return response.bodyBytes;
  }
  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body ?? const {});
  Future<dynamic> put(String path, [Object? body]) =>
      _send('PUT', path, body ?? const {});
  Future<dynamic> delete(String path, [Object? body]) =>
      _send('DELETE', path, body);
  Future<dynamic> patch(String path, [Object? body]) =>
      _send('PATCH', path, body ?? const {});

  /// PUT raw bytes (used for the signed audio/photo/document upload URLs, which
  /// authenticate themselves — no Bearer header needed). Extra headers let a
  /// document upload pass its filename along via X-Filename.
  Future<dynamic> putBytes(String path, List<int> bytes, String mime,
      {Map<String, String>? headers}) async {
    final response = await http
        .put(resolveApiUri(path),
            headers: {
              'Content-Type': mime,
              if (_fr) 'X-Btw-Lang': 'fr',
              ...?headers,
            },
            body: bytes)
        .timeout(const Duration(seconds: 60));
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }
    if (response.statusCode >= 400) {
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : (_fr
              ? 'Le téléversement a échoué (${response.statusCode}). Veuillez réessayer.'
              : 'Upload failed (${response.statusCode}). Please try again.');
      throw ApiException(response.statusCode, message);
    }
    return data;
  }
}

/// True for an account that already uses Between: it saw the walkthrough on
/// another device, or it is more than two days old. The walkthrough then
/// doesn't start by itself (it can still be replayed).
bool returningAccount(Map<String, dynamic>? raw) {
  if (raw == null) return false;
  if (raw['tour_seen_at'] != null) return true;
  final made = DateTime.tryParse(raw['created_at'] as String? ?? '');
  return made != null && DateTime.now().difference(made).inHours > 48;
}
