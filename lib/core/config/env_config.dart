/// Optional build-time settings for local development.
class EnvConfig {
  EnvConfig._();

  static const useMockData = bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true);
  static const openWeatherApiKey = String.fromEnvironment('OPENWEATHER_API_KEY');

  static bool get isWeatherApiConfigured => openWeatherApiKey.trim().isNotEmpty;
}
