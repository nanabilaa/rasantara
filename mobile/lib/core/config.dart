class AppConfig {
  // Override for hosted builds: --dart-define=API_BASE_URL=https://your-domain/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
}
