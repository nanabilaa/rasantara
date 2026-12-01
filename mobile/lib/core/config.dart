class AppConfig {
  // 10.0.2.2 = "localhost laptop" dilihat dari emulator Android.
  // Kalau pakai HP asli, ganti ke IP laptop, misal http://192.168.1.10:8000/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );
}