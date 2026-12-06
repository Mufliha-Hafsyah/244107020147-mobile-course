import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_config.dart';
import '../core/secure_logger.dart';
import '../core/secret_store.dart';

class AiService {
  AiService({
    SecretStore? secretStore,
    this._fakeAsk,
    String? apiUrl,
  }) : _secretStore = secretStore ?? SecureSecretStore(),
       _apiUrl = apiUrl ?? AppConfig.aiApiUrl;

  static const _apiKeyStorageKey = 'ai_api_key';

  final SecretStore _secretStore;
  final Future<String> Function(String prompt)? _fakeAsk;
  final String _apiUrl;

  bool isValidPrompt(String prompt) {
    return prompt.trim().isNotEmpty;
  }

  Future<String> _sendRequest(List<Map<String, dynamic>> parts) async {
    if (!AppConfig.isHttpsUrl(_apiUrl)) {
      throw Exception('Konfigurasi endpoint AI tidak valid (wajib HTTPS).');
    }

    final apiKey = (await _secretStore.read(_apiKeyStorageKey))?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key tidak tersedia. Silakan atur di pengaturan.');
    }

    final response = await http
        .post(
          Uri.parse(_apiUrl),
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode({
            'contents': [
              {'parts': parts},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>;
      final content = candidates[0]['content'] as Map<String, dynamic>;
      final responseParts = content['parts'] as List<dynamic>;
      return responseParts[0]['text'] as String;
    } else {
      SecureLogger.logDebug(
        'AI API error status=${response.statusCode}',
        name: 'ai.service',
      );
      throw Exception('Gagal memanggil layanan AI (${response.statusCode}).');
    }
  }

  Future<String> ask(String question) async {
    if (!isValidPrompt(question)) {
      throw ArgumentError('Prompt tidak boleh kosong.');
    }
    if (_fakeAsk != null) {
      return _fakeAsk(question);
    }
    return _sendRequest([
      {'text': question},
    ]);
  }

  Future<String> askWithImage(String base64Image, String prompt) async {
    if (!isValidPrompt(prompt)) {
      throw ArgumentError('Prompt tidak boleh kosong.');
    }
    return _sendRequest([
      {
        'inline_data': {'mime_type': 'image/jpeg', 'data': base64Image},
      },
      {'text': prompt},
    ]);
  }

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('API key tidak boleh kosong.');
    }
    await _secretStore.write(_apiKeyStorageKey, trimmed);
  }

  Future<bool> hasApiKey() async {
    final key = await _secretStore.read(_apiKeyStorageKey);
    return key != null && key.trim().isNotEmpty;
  }

  Future<void> deleteApiKey() async {
    await _secretStore.delete(_apiKeyStorageKey);
  }
}