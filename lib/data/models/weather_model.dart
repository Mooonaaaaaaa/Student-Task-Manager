class WeatherModel {
  final double temperature;
  final int weatherCode;

  WeatherModel({
    required this.temperature,
    required this.weatherCode,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      temperature: (json['current_weather']['temperature'] as num).toDouble(),
      weatherCode: json['current_weather']['weathercode'] as int,
    );
  }

  // Convert WMO Weather code to an icon
  String get iconAsset {
    if (weatherCode == 0) return '☀️'; // Clear sky
    if (weatherCode >= 1 && weatherCode <= 3) return '🌤️'; // Partly cloudy
    if (weatherCode >= 45 && weatherCode <= 48) return '🌫️'; // Fog
    if (weatherCode >= 51 && weatherCode <= 67) return '🌧️'; // Drizzle/Rain
    if (weatherCode >= 71 && weatherCode <= 77) return '❄️'; // Snow
    if (weatherCode >= 80 && weatherCode <= 82) return '🌦️'; // Rain showers
    if (weatherCode >= 95) return '⛈️'; // Thunderstorm
    return '☁️';
  }

  String get conditionText {
    if (weatherCode == 0) return 'Clear';
    if (weatherCode >= 1 && weatherCode <= 3) return 'Cloudy';
    if (weatherCode >= 45 && weatherCode <= 48) return 'Foggy';
    if (weatherCode >= 51 && weatherCode <= 67) return 'Rain';
    if (weatherCode >= 71 && weatherCode <= 77) return 'Snow';
    if (weatherCode >= 95) return 'Storm';
    return 'Unknown';
  }
}
