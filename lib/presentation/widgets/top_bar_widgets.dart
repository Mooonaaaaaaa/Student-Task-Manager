import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../data/models/weather_model.dart';
import '../../../data/repositories/api_repository.dart';
import '../pages/weather_page.dart';
import 'package:intl/intl.dart';

class RealTimeClockWidget extends StatefulWidget {
  const RealTimeClockWidget({super.key});

  @override
  State<RealTimeClockWidget> createState() => _RealTimeClockWidgetState();
}

class _RealTimeClockWidgetState extends State<RealTimeClockWidget> {
  late Stream<DateTime> _clockStream;

  @override
  void initState() {
    super.initState();
    _clockStream = Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF544E58),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: StreamBuilder<DateTime>(
        stream: _clockStream,
        initialData: DateTime.now(),
        builder: (context, snapshot) {
          final time = snapshot.data!;
          final formattedTime = DateFormat('h:mm:ss a').format(time);
          return Text(
            formattedTime,
            style: const TextStyle(color: Color(0xFFF9A1A9), fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
          );
        },
      ),
    );
  }
}

class WeatherWidget extends StatefulWidget {
  const WeatherWidget({super.key});

  @override
  State<WeatherWidget> createState() => _WeatherWidgetState();
}

class _WeatherWidgetState extends State<WeatherWidget> {
  final ApiRepository _apiRepository = ApiRepository();
  Future<WeatherModel>? _weatherFuture;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _initWeather();
  }

  Future<void> _initWeather() async {
    try {
      Position position = await _determinePosition();
      setState(() {
        _weatherFuture = _apiRepository.fetchCurrentWeather(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });
    } catch (e) {
      setState(() {
        _weatherFuture = _apiRepository.fetchCurrentWeather(37.7749, -122.4194);
        _isLoadingLocation = false;
      });
      debugPrint("Failed to get location, using fallback: $e");
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied.');
    } 

    return await Geolocator.getCurrentPosition();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingLocation) {
      return _buildContainer(
        context,
        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54)),
      );
    }

    return FutureBuilder<WeatherModel>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildContainer(
            context,
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54)),
          );
        }
        
        if (snapshot.hasError || !snapshot.hasData) {
          return _buildContainer(
            context,
            const Icon(Icons.cloud_off_rounded, color: Colors.white54, size: 18),
          );
        }

        final weather = snapshot.data!;
        
        return _buildContainer(
          context,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(weather.iconAsset, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                '${weather.temperature.round()}°C',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContainer(BuildContext context, Widget child) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherPage()));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF544E58),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: child,
      ),
    );
  }
}
