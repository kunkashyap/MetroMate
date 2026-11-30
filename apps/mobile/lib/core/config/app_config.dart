enum Environment { dev, production }

class AppConfig {
  AppConfig._();

  static const String _baseUrlOverride =
      String.fromEnvironment('BASE_URL', defaultValue: '');

  static const String baseUrl = _baseUrlOverride.isEmpty
      ? 'http://10.0.2.2:8080/api/v1'
      : _baseUrlOverride;

  static String get wsUrl {
    final base = baseUrl.replaceFirst(RegExp(r'^http'), 'ws');
    return '$base/ws';
  }

  static const bool isProduction = bool.fromEnvironment('dart.vm.product');

  static Environment get environment =>
      isProduction ? Environment.production : Environment.dev;

  static const int connectTimeoutSeconds = 30;
  static const int receiveTimeoutSeconds = 30;
  static const int sendTimeoutSeconds = 30;

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String tokenExpiryKey = 'token_expiry';
}
