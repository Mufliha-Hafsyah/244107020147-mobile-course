/// Konfigurasi runtime aplikasi yang disuntikkan melalui `--dart-define`.
/// Catatan: `--dart-define` adalah konfigurasi environment, bukan tempat menyimpan secret rahasia.
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://jsonplaceholder.typicode.com',
  );

  static const aiApiUrl = String.fromEnvironment(
    'AI_API_URL',
    defaultValue:
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent',
  );

  /// Memastikan endpoint selalu menggunakan HTTPS dan host valid.
  static bool isHttpsUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
}