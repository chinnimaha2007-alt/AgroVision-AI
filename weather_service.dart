import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../database/offline_database.dart';
import '../models/weather_report.dart';

class WeatherService {
  final OfflineDatabase _db = OfflineDatabase();

  // Hyderabad defaults
  static const double _defaultLat = 17.3850;
  static const double _defaultLon = 78.4867;
  static const String _defaultCity = 'Hyderabad';

  Future<WeatherReport> getWeather({String? city}) async {
    final connectivity = await Connectivity().checkConnectivity();
    final isOffline = connectivity.contains(ConnectivityResult.none);
    final searchCity = city ?? _defaultCity;

    if (isOffline) {
      return _getOfflineReport(searchCity);
    }

    try {
      double lat = _defaultLat;
      double lon = _defaultLon;
      String locationName = searchCity;

      if (city == null || city.toLowerCase().trim() == _defaultCity.toLowerCase()) {
        final position = await _determinePosition();
        if (position != null) {
          lat = position.latitude;
          lon = position.longitude;
          locationName = 'Current Location';
        }
      } else {
        // Simple hardcoded lat/lon mapping for major mandis to keep search functional
        final c = city.toLowerCase().trim();
        if (c == 'warangal') {
          lat = 17.9784; lon = 79.5941;
        } else if (c == 'guntur') {
          lat = 16.3067; lon = 80.4365;
        } else if (c == 'nizamabad') {
          lat = 18.6725; lon = 78.0941;
        } else if (c == 'bhopal') {
          lat = 23.2599; lon = 77.4126;
        } else if (c == 'indore') {
          lat = 22.7196; lon = 75.8577;
        }
      }

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?'
        'latitude=$lat&longitude=$lon'
        '&current=temperature_2m,relative_humidity_2m,weather_code'
        '&daily=precipitation_probability_max&timezone=auto'
      );

      final response = await http.get(url).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final current = data['current'];
        final temp = (current['temperature_2m'] as num).toDouble();
        final humidity = (current['relative_humidity_2m'] as num).toInt();
        final code = (current['weather_code'] as num).toInt();
        
        final daily = data['daily'];
        final rainProb = daily != null && daily['precipitation_probability_max'] != null
            ? (daily['precipitation_probability_max'][0] as num).toInt()
            : 0;

        final condition = _mapWeatherCode(code);
        final advisory = _generateAdvisory(temp, rainProb);
        final rainForecast = '$rainProb%';

        final report = WeatherReport(
          location: locationName,
          temperature: temp,
          condition: condition,
          humidity: humidity,
          advisory: advisory,
          rainForecast: rainForecast,
        );

        // Cache weather data
        await _db.saveWeatherCache(locationName, {
          'temp': temp,
          'condition': condition,
          'humidity': humidity,
          'advisory': advisory,
        });

        return report;
      }
    } catch (_) {
      // Fallback to cache on exception
    }

    return _getOfflineReport(searchCity);
  }

  Future<WeatherReport> _getOfflineReport(String city) async {
    final cached = await _db.getWeatherCache(city);
    if (cached != null) {
      return WeatherReport(
        location: '${cached['city'].toUpperCase()} (Offline Cache)',
        temperature: cached['temp'] ?? 29.5,
        condition: cached['condition'] ?? 'Partly cloudy',
        humidity: cached['humidity'] ?? 68,
        advisory: cached['advisory'] ?? 'Operating offline. Verify local soil moisture manually.',
        rainForecast: 'Unknown',
      );
    }

    return WeatherReport(
      location: '$city (Offline)',
      temperature: 29.5,
      condition: 'Partly cloudy',
      humidity: 68,
      advisory: 'Good weather for field checks. Ensure proper soil moisture.',
      rainForecast: 'N/A',
    );
  }

  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 4),
      );
    } catch (_) {
      return null;
    }
  }

  String _mapWeatherCode(int code) {
    if (code == 0) return 'Clear Sky';
    if (code >= 1 && code <= 3) return 'Partly Cloudy';
    if (code == 45 || code == 48) return 'Foggy';
    if (code >= 51 && code <= 55) return 'Drizzle';
    if (code >= 61 && code <= 65) return 'Rainy';
    if (code >= 71 && code <= 77) return 'Snowy';
    if (code >= 80 && code <= 82) return 'Showers';
    if (code >= 95 && code <= 99) return 'Thunderstorm';
    return 'Cloudy';
  }

  String _generateAdvisory(double temp, int rainProb) {
    if (rainProb > 50) {
      return 'High probability of rain ($rainProb%). Avoid spraying fertilizers or insecticides. Ensure drainage is clear.';
    }
    if (temp > 36) {
      return 'Hot conditions (${temp.toStringAsFixed(1)}°C). Irrigate early in the morning or after sunset to minimize transpiration stress.';
    }
    if (temp < 16) {
      return 'Cool weather (${temp.toStringAsFixed(1)}°C). Watch out for early morning dew and rust spots on vegetable leaves.';
    }
    return 'Moderate temperature & low risk. Great window for harvesting, transplanting, and soil weeding.';
  }
}
