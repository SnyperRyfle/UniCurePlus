// ADDED: Centralized API base URL configuration supporting --dart-define overrides
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost/uitm_api',
  );

  static Uri uri(String endpoint) => Uri.parse('$baseUrl/$endpoint');
}