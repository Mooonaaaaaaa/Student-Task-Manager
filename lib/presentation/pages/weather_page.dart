import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  bool _isLoading = true;
  String _locationName = "Loading...";
  double _temp = 0.0;
  double _feelsLike = 0.0;
  double _windSpeed = 0.0;
  int _humidity = 0;
  String _conditionText = "Clear";
  IconData _conditionIcon = Icons.wb_sunny_rounded;
  
  List<dynamic> _hourlyForecast = [];
  List<dynamic> _dailyForecast = [];

  @override
  void initState() {
    super.initState();
    _initWeather();
  }

  Future<void> _initWeather() async {
    try {
      Position? position;
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission != LocationPermission.denied && permission != LocationPermission.deniedForever) {
          position = await Geolocator.getCurrentPosition();
        }
      }
      
      final lat = position?.latitude ?? 14.5995; // Default Manila
      final lon = position?.longitude ?? 120.9842;
      
      String locName = "Current Location";
      if (position != null) {
        try {
          List<Placemark> placemarks = await placemarkFromCoordinates(lat, lon);
          if (placemarks.isNotEmpty) {
            final place = placemarks.first;
            locName = "${place.locality ?? place.subAdministrativeArea ?? place.administrativeArea}, ${place.country}";
          }
        } catch (_) {
          // Fallback if reverse geocoding fails
        }
      } else {
        locName = "Manila, PH";
      }

      await _fetchWeatherData(lat, lon, locName);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _locationName = "Error detecting location";
        });
      }
    }
  }

  Future<void> _fetchWeatherData(double lat, double lon, String locName) async {
    setState(() {
      _isLoading = true;
      _locationName = locName;
    });

    try {
      final url = Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,relative_humidity_2m,apparent_temperature,wind_speed_10m,weather_code&hourly=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto');
      
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final current = data['current'];
        final hourly = data['hourly'];
        final daily = data['daily'];
        
        setState(() {
          _temp = (current['temperature_2m'] as num).toDouble();
          _feelsLike = (current['apparent_temperature'] as num).toDouble();
          _humidity = (current['relative_humidity_2m'] as num).toInt();
          _windSpeed = (current['wind_speed_10m'] as num).toDouble();
          
          final code = current['weather_code'] as int;
          final condition = _getConditionFromCode(code);
          _conditionText = condition.text;
          _conditionIcon = condition.icon;
          
          final currentIso = current['time'] as String;
          final currentHourIndex = (hourly['time'] as List).indexWhere((t) => (t as String).startsWith(currentIso.substring(0, 13)));
          int startIndex = currentHourIndex != -1 ? currentHourIndex : 0;
          
          _hourlyForecast = [];
          for (int i = 0; i < 24; i++) {
            if (startIndex + i < (hourly['time'] as List).length) {
              _hourlyForecast.add({
                'time': hourly['time'][startIndex + i],
                'temp': hourly['temperature_2m'][startIndex + i],
                'code': hourly['weather_code'][startIndex + i],
              });
            }
          }
          
          _dailyForecast = [];
          for (int i = 0; i < (daily['time'] as List).length; i++) {
            _dailyForecast.add({
              'time': daily['time'][i],
              'temp_max': daily['temperature_2m_max'][i],
              'temp_min': daily['temperature_2m_min'][i],
              'code': daily['weather_code'][i],
            });
          }
          
          _isLoading = false;
        });
      } else {
        throw Exception("Failed to fetch");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _locationName = "Error fetching data";
        });
      }
    }
  }

  Future<void> _searchLocation(String query) async {
    if (query.trim().isEmpty) return;

    setState(() => _isLoading = true);
    
    try {
      final url = Uri.parse('https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(query)}&count=1&language=en&format=json');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && (data['results'] as List).isNotEmpty) {
          final result = data['results'][0];
          final lat = result['latitude'];
          final lon = result['longitude'];
          final name = result['name'];
          final country = result['country'] ?? '';
          
          await _fetchWeatherData(lat, lon, country.isNotEmpty ? "$name, $country" : name);
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Could not find location '$query'"), backgroundColor: Colors.redAccent),
            );
            setState(() => _isLoading = false);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error searching for location"), backgroundColor: Colors.redAccent),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSearchDialog() {
    final TextEditingController searchController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text("Search Location", style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: searchController,
            style: const TextStyle(color: Colors.white),
            cursorColor: const Color(0xFFFF2D55),
            decoration: InputDecoration(
              hintText: "Enter city name (e.g., Tokyo)",
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF2D55))),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2))),
            ),
            onSubmitted: (val) {
              Navigator.pop(context);
              _searchLocation(val);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _searchLocation(searchController.text);
              },
              child: const Text("Search", style: TextStyle(color: Color(0xFFFF2D55), fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  ({String text, IconData icon}) _getConditionFromCode(int code) {
    if (code == 0) return (text: "Clear sky", icon: Icons.wb_sunny_rounded);
    if (code <= 3) return (text: "Partly cloudy", icon: Icons.cloud_queue_rounded);
    if (code <= 48) return (text: "Foggy", icon: Icons.foggy);
    if (code <= 67) return (text: "Rainy", icon: Icons.water_drop_rounded);
    if (code <= 77) return (text: "Snowy", icon: Icons.ac_unit_rounded);
    return (text: "Stormy", icon: Icons.thunderstorm_rounded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111111), // Deep dark background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Weather Forecast",
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: _showSearchDialog,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF2D55)))
          : RefreshIndicator(
              onRefresh: _initWeather,
              color: const Color(0xFFFF2D55),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCurrentWeatherCard(),
                    const SizedBox(height: 32),
                    const Text("Hourly Forecast", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildHourlyForecast(),
                    const SizedBox(height: 32),
                    const Text("7-Day Forecast", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildDailyForecast(),
                    const SizedBox(height: 48), // Bottom padding
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCurrentWeatherCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Soft dark surface
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFFFF2D55), size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _locationName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Icon(_conditionIcon, color: Colors.white, size: 80),
          const SizedBox(height: 16),
          Text(
            "${_temp.round()}°",
            style: const TextStyle(color: Colors.white, fontSize: 72, fontWeight: FontWeight.w800, height: 1.0),
          ),
          const SizedBox(height: 4),
          Text(
            _conditionText,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 20, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMiniStat(Icons.thermostat_rounded, "${_feelsLike.round()}°", "Feels Like"),
                Container(width: 1, height: 40, color: Colors.white24),
                _buildMiniStat(Icons.water_drop_outlined, "$_humidity%", "Humidity"),
                Container(width: 1, height: 40, color: Colors.white24),
                _buildMiniStat(Icons.air_rounded, "${_windSpeed.round()} km/h", "Wind"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildHourlyForecast() {
    if (_hourlyForecast.isEmpty) return const SizedBox();
    
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _hourlyForecast.length,
        itemBuilder: (context, index) {
          final hourData = _hourlyForecast[index];
          final dt = DateTime.parse(hourData['time']);
          final timeStr = DateFormat.j().format(dt); // e.g., "3 PM"
          final temp = (hourData['temp'] as num).round();
          final condition = _getConditionFromCode(hourData['code'] as int);
          
          final isNow = index == 0;

          return Container(
            width: 70,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: isNow ? const Color(0xFFFF2D55).withValues(alpha: 0.15) : const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(20),
              border: isNow ? Border.all(color: const Color(0xFFFF2D55).withValues(alpha: 0.5)) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isNow ? "Now" : timeStr,
                  style: TextStyle(
                    color: isNow ? const Color(0xFFFF2D55) : Colors.white70, 
                    fontWeight: isNow ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Icon(condition.icon, color: Colors.white, size: 24),
                const SizedBox(height: 12),
                Text(
                  "$temp°",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDailyForecast() {
    if (_dailyForecast.isEmpty) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: _dailyForecast.asMap().entries.map((entry) {
          final index = entry.key;
          final dayData = entry.value;
          
          final dt = DateTime.parse(dayData['time']);
          final dayStr = index == 0 ? "Today" : DateFormat.EEEE().format(dt); // e.g., "Monday"
          
          final tempMax = (dayData['temp_max'] as num).round();
          final tempMin = (dayData['temp_min'] as num).round();
          final condition = _getConditionFromCode(dayData['code'] as int);

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    dayStr,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(condition.icon, color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text("$tempMin°", style: const TextStyle(color: Colors.white54, fontSize: 16, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 16),
                      // Mock temperature bar for visuals
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Colors.blue, Colors.orange]),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text("$tempMax°", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
