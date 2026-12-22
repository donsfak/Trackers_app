import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Why the assistant could not answer, in words the user can act on.
class AssistantException implements Exception {
  const AssistantException(this.message);

  final String message;

  @override
  String toString() => 'AssistantException: $message';
}

/// Calls the Gemini REST API.
///
/// Contents stay plain JSON on purpose: the API rejects a conversation whose
/// function calls come back without their `id` and `thoughtSignature`, so what
/// the model sent must be returned untouched.
class GeminiClient {
  GeminiClient({required this.apiKey, required this.model, http.Client? client})
      : _client = client ?? http.Client();

  /// Google keeps this alias on its current Flash model, so the assistant does
  /// not stop when a version is retired.
  static const defaultModel = 'gemini-flash-latest';

  static const _timeout = Duration(seconds: 45);

  final String apiKey;
  final String model;
  final http.Client _client;

  /// Returns the model's next turn, to append as is to [contents].
  Future<Map<String, dynamic>> generate({
    required String instructions,
    required List<Map<String, dynamic>> contents,
    required List<Map<String, dynamic>> functions,
  }) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.https(
              'generativelanguage.googleapis.com',
              '/v1beta/models/$model:generateContent',
            ),
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': instructions},
                ],
              },
              'contents': contents,
              'tools': [
                {'functionDeclarations': functions},
              ],
            }),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const AssistantException(
          'The assistant took too long to answer. Try again.');
    } catch (_) {
      // No connection: a ClientException, or a SocketException on some devices.
      throw const AssistantException(
          'The assistant could not be reached. Check your connection.');
    }

    final body = _decode(response);
    if (response.statusCode != 200) throw _failure(response.statusCode, body);

    if (body
        case {
          'candidates': [{'content': final Map<String, dynamic> content}, ...]
        } when content['parts'] is List) {
      return {'role': 'model', ...content};
    }
    throw const AssistantException(
        'The assistant had no answer. Try to word it differently.');
  }

  void close() => _client.close();

  static Map<String, dynamic> _decode(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      return body is Map<String, dynamic> ? body : const {};
    } on FormatException {
      return const {};
    }
  }

  AssistantException _failure(int status, Map<String, dynamic> body) {
    final invalidKey = jsonEncode(body).contains('API_KEY_INVALID');
    return AssistantException(switch (status) {
      400 when invalidKey => 'The Gemini API key is not valid.',
      401 || 403 => 'The Gemini API key is not allowed to use the assistant.',
      404 => 'The model "$model" is not available. Check GEMINI_MODEL.',
      429 => 'The Gemini usage limit is reached. Try again later.',
      >= 500 => 'The assistant is unavailable for now. Try again later.',
      _ => 'The assistant could not answer (error $status).',
    });
  }
}
