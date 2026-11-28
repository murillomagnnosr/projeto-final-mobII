import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Falha ao falar com a API, já com uma mensagem pronta para o usuário.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;

  /// Status HTTP da resposta; `null` quando nem houve resposta (rede/timeout).
  final int? statusCode;

  bool get isNetworkError => statusCode == null;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Mensagem amigável para qualquer erro vindo da camada de dados.
String describeError(Object error, String fallback) =>
    error is ApiException ? error.message : fallback;

/// Cliente HTTP/JSON fino sobre `package:http`.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> put(String path, Object body) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) => _send('DELETE', path);

  void close() => _client.close();

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null) uri = uri.replace(queryParameters: query);

    final request = http.Request(method, uri);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      ).timeout(timeout);
    } on TimeoutException {
      throw const ApiException('O servidor demorou demais para responder.');
    } on http.ClientException {
      throw const ApiException('Sem conexão com o servidor.');
    }

    final text = utf8.decode(response.bodyBytes);
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (ok) {
      if (text.isEmpty) return null;
      try {
        return jsonDecode(text);
      } on FormatException {
        throw ApiException(
          'Resposta inválida do servidor.',
          statusCode: response.statusCode,
        );
      }
    }
    throw ApiException(
      _errorMessage(text) ?? 'Erro ${response.statusCode} no servidor.',
      statusCode: response.statusCode,
    );
  }

  /// Lê `{"error": {"message": "..."}}`, o formato de erro da API.
  static String? _errorMessage(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map && decoded['error'] is Map) {
        final message = (decoded['error'] as Map)['message'];
        if (message is String && message.isNotEmpty) return message;
      }
    } on FormatException {
      // corpo não é JSON
    }
    return null;
  }
}
