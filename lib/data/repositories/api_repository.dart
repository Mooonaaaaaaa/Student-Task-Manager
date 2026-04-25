import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/quote_model.dart';
import '../models/weather_model.dart';

class ApiRepository {
  // Using dummyjson quotes as a reliable fallback/primary source for motivational quotes
  final String _baseUrl = 'https://dummyjson.com/quotes/random';

  Future<QuoteModel> fetchRandomQuote() async {
    try {
      final response = await http.get(Uri.parse(_baseUrl));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return QuoteModel.fromJson(data);
      } else {
        throw Exception('Failed to load quote');
      }
    } catch (e) {
      throw Exception('Error fetching quote: $e');
    }
  }

  Future<WeatherModel> fetchCurrentWeather(double latitude, double longitude) async {
    final String weatherUrl = 
        'https://api.open-meteo.com/v1/forecast?latitude=$latitude&longitude=$longitude&current_weather=true';
        
    try {
      final response = await http.get(Uri.parse(weatherUrl));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return WeatherModel.fromJson(data);
      } else {
        throw Exception('Failed to load weather data');
      }
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }
}
