import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'errors.dart';

typedef JsonMap = Map<String, dynamic>;

class PetDbFunction {
  const PetDbFunction({
    required this.name,
    required this.args,
    required this.returns,
  });

  final String name;
  final List<PetDbFunctionArg> args;
  final String returns;

  factory PetDbFunction.fromJson(JsonMap json) {
    final rawArgs = json['args'];
    return PetDbFunction(
      name: json['name'] as String? ?? '',
      returns: json['returns'] as String? ?? '',
      args: rawArgs is List
          ? rawArgs
              .whereType<Map>()
              .map((item) => PetDbFunctionArg.fromJson(JsonMap.from(item)))
              .toList()
          : const [],
    );
  }
}

class PetDbFunctionArg {
  const PetDbFunctionArg({required this.name, required this.type});

  final String name;
  final String type;

  factory PetDbFunctionArg.fromJson(JsonMap json) {
    return PetDbFunctionArg(
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? '',
    );
  }
}

class LoginResult {
  const LoginResult({required this.token, required this.expiresAt});

  final String token;
  final DateTime expiresAt;
}

class PetDbClient {
  PetDbClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  })  : baseUrl = normalizeBaseUrl(baseUrl),
        _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  String baseUrl;
  final Duration timeout;
  final http.Client _http;
  final bool _ownsClient;

  String? token;
  DateTime? expiresAt;
  Future<void> Function()? reauthenticate;

  List<String> queryCatalog = const [];
  List<PetDbFunction> functionCatalog = const [];

  static String normalizeBaseUrl(String url) {
    var value = url.trim();
    if (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  void close() {
    if (_ownsClient) _http.close();
  }

  Future<LoginResult> login(String username, String password) async {
    final response = await _raw(
      'POST',
      '/auth/login',
      body: {'username': username, 'password': password},
      auth: false,
    );
    if (response.statusCode == 429) {
      throw _errorFrom(response);
    }
    if (response.statusCode == 401) {
      throw PetDbAuthException(_messageFrom(response));
    }
    if (response.statusCode != 200) {
      throw _errorFrom(response);
    }
    final json = _jsonObject(response);
    final nextToken = json['token'] as String?;
    final expires = json['expires_at'] as String?;
    if (nextToken == null || nextToken.isEmpty) {
      throw PetDbException(500, 'Login did not return a token');
    }
    token = nextToken;
    expiresAt = expires == null ? null : DateTime.tryParse(expires)?.toUtc();
    return LoginResult(
      token: nextToken,
      expiresAt: expiresAt ?? DateTime.now().toUtc().add(const Duration(hours: 24)),
    );
  }

  Future<void> loadCatalog() async {
    final queryJson = await _authorizedJson('GET', '/queries');
    final functionJson = await _authorizedJson('GET', '/functions');
    final queries = queryJson['queries'];
    queryCatalog = queries is List
        ? queries.map((item) => item.toString()).toList()
        : const [];
    final functions = functionJson['functions'];
    functionCatalog = functions is List
        ? functions
            .whereType<Map>()
            .map((item) => PetDbFunction.fromJson(JsonMap.from(item)))
            .toList()
        : const [];
  }

  Future<List<JsonMap>> query(
    String name, {
    int limit = 100,
    int offset = 0,
  }) async {
    final path =
        '/queries/${Uri.encodeComponent(name)}?limit=$limit&offset=$offset';
    try {
      final json = await _authorizedJson('GET', path);
      return _rows(json);
    } on PetDbException catch (error) {
      if (error.isNotFound) {
        await loadCatalog();
      }
      rethrow;
    }
  }

  Future<List<JsonMap>> queryAll(String name, {int pageSize = 1000}) async {
    final rows = <JsonMap>[];
    var offset = 0;
    while (true) {
      final page = await query(name, limit: pageSize, offset: offset);
      rows.addAll(page);
      if (page.length < pageSize) return rows;
      offset += pageSize;
    }
  }

  Future<List<JsonMap>> callFunction(
    String name, [
    JsonMap args = const {},
  ]) async {
    try {
      final json = await _authorizedJson(
        'POST',
        '/functions/${Uri.encodeComponent(name)}',
        body: {'args': args},
      );
      return _rows(json);
    } on PetDbException catch (error) {
      if (error.isNotFound) {
        await loadCatalog();
      }
      rethrow;
    }
  }

  Future<JsonMap> _authorizedJson(
    String method,
    String path, {
    Object? body,
  }) async {
    if (token == null || token!.isEmpty) {
      await _reauthOrThrow();
    }
    var response = await _raw(method, path, body: body, auth: true);
    if (response.statusCode == 401) {
      await _reauthOrThrow();
      response = await _raw(method, path, body: body, auth: true);
      if (response.statusCode == 401) {
        throw PetDbAuthException(_messageFrom(response));
      }
    }
    if (response.statusCode != 200) {
      throw _errorFrom(response);
    }
    return _jsonObject(response);
  }

  Future<void> _reauthOrThrow() async {
    final callback = reauthenticate;
    if (callback == null) {
      throw PetDbAuthException('Sign in required');
    }
    await callback();
    if (token == null || token!.isEmpty) {
      throw PetDbAuthException('Sign in required');
    }
  }

  Future<http.Response> _raw(
    String method,
    String path, {
    Object? body,
    required bool auth,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{};
    if (body != null) {
      headers['Content-Type'] = 'application/json';
    }
    if (auth && token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    try {
      final encoded = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          return await _http.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          return await _http
              .post(uri, headers: headers, body: encoded)
              .timeout(timeout);
        default:
          throw PetDbException(405, 'Unsupported method $method');
      }
    } on TimeoutException {
      throw PetDbException(0, 'The server did not respond in time');
    } on http.ClientException catch (error) {
      throw PetDbException(0, error.message);
    }
  }

  JsonMap _jsonObject(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return JsonMap.from(decoded);
    } catch (_) {
      // Fall through to the plain-text error below.
    }
    throw PetDbException(
      response.statusCode,
      response.body.trim().isEmpty
          ? 'Unexpected response from the server'
          : response.body.trim(),
    );
  }

  List<JsonMap> _rows(JsonMap json) {
    final rows = json['rows'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => JsonMap.from(row))
        .toList();
  }

  PetDbException _errorFrom(http.Response response) {
    Duration? retryAfter;
    final header = response.headers['retry-after'];
    if (header != null) {
      final seconds = int.tryParse(header);
      if (seconds != null) retryAfter = Duration(seconds: seconds);
    }
    return PetDbException(
      response.statusCode,
      _messageFrom(response),
      retryAfter: retryAfter,
    );
  }

  String _messageFrom(http.Response response) {
    final text = response.body.trim();
    if (text.isEmpty) {
      return 'Request failed (${response.statusCode})';
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } catch (_) {
      // Router errors are plain text.
    }
    return text;
  }
}
