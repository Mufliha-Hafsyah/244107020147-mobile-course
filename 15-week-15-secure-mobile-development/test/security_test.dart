import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';
import 'package:week5_offline_notes/core/app_config.dart';
import 'package:week5_offline_notes/core/network_security.dart';
import 'package:week5_offline_notes/core/secret_store.dart';
import 'package:week5_offline_notes/core/secure_logger.dart';

class FakeSecretStore implements SecretStore {
  final Map<String, String> _data = {};

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

void main() {
  group('SecretStore & AiService Security Tests', () {
    late FakeSecretStore store;
    late AiService aiService;

    setUp(() {
      store = FakeSecretStore();
      aiService = AiService(secretStore: store);
    });

    test('saveApiKey dan deleteApiKey mengelola kredensial dengan benar', () async {
      expect(await aiService.hasApiKey(), isFalse);

      await aiService.saveApiKey('  AIzaFakeTestKey1234567890  ');
      expect(await aiService.hasApiKey(), isTrue);
      expect(await store.read('ai_api_key'), 'AIzaFakeTestKey1234567890');

      await aiService.deleteApiKey();
      expect(await aiService.hasApiKey(), isFalse);
      expect(await store.read('ai_api_key'), isNull);
    });

    test('saveApiKey menolak nilai kosong atau hanya spasi', () async {
      await expectLater(
        () => aiService.saveApiKey('   '),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('ask gagal dengan pesan aman jika API key tidak tersedia', () async {
      expect(
        () => aiService.ask('Halo'),
        throwsA(
          predicate<Object>(
            (e) =>
                e.toString().contains('API key tidak tersedia') &&
                !e.toString().contains('AIza'),
          ),
        ),
      );
    });

    test('ask menolak endpoint non-HTTPS (uji negatif)', () async {
      await store.write('ai_api_key', 'AIzaFakeTestKey1234567890');
      final insecureService = AiService(
        secretStore: store,
        apiUrl: 'http://insecure.example.com/v1/ai',
      );

      expect(
        () => insecureService.ask('Tes'),
        throwsA(
          predicate<Object>(
            (e) => e.toString().contains('wajib HTTPS'),
          ),
        ),
      );
    });
  });

  group('AppConfig, SecureLogger, dan Network Security Tests', () {
    test('AppConfig.isHttpsUrl hanya menerima HTTPS valid', () {
      expect(AppConfig.isHttpsUrl('https://api.example.ac.id'), isTrue);
      expect(AppConfig.isHttpsUrl('http://api.example.ac.id'), isFalse);
      expect(AppConfig.isHttpsUrl('not-a-url'), isFalse);
    });

    test('SecureLogger.redact menyamarkan API key dan Bearer token', () {
      const rawLog =
          'Header x-goog-api-key=AIzaSyDummyKey1234567890 Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.abc';
      final sanitized = SecureLogger.redact(rawLog);

      expect(sanitized, isNot(contains('AIzaSyDummyKey1234567890')));
      expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9.abc')));
      expect(sanitized, contains('[REDACTED_API_KEY]'));
      expect(sanitized, contains('Bearer [REDACTED_TOKEN]'));
    });

    test('buildSecureDio mengonfigurasi timeout dan HTTPS baseUrl', () {
      final dio = buildSecureDio(baseUrl: 'https://jsonplaceholder.typicode.com');
      expect(dio.options.baseUrl, 'https://jsonplaceholder.typicode.com');
      expect(dio.options.connectTimeout, const Duration(seconds: 15));
    });
  });
}