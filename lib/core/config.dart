class AppConfig {
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://schoolproject-api.onrender.com',
  );

  static const Duration timeout = Duration(seconds: 90);
}
