import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/weather_report.dart';
import '../services/weather_service.dart';
import '../widgets/agro_card.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  static const route = '/weather';

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final _cityController = TextEditingController();
  late Future<WeatherReport> _future;

  @override
  void initState() {
    super.initState();
    // Default call triggers geolocator location lookup
    _future = context.read<WeatherService>().getWeather();
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      final cityText = _cityController.text.trim();
      _future = context.read<WeatherService>().getWeather(
        city: cityText.isEmpty ? null : cityText,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Weather Advisory')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'Enter village or city',
                    hintText: 'Leave empty for current location',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                tooltip: 'Refresh weather',
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FutureBuilder<WeatherReport>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text('Fetching real-time weather...', style: TextStyle(fontStyle: FontStyle.italic)),
                      ],
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text('Failed to load weather: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: Text('No weather data available.'));
              }
              
              final report = snapshot.data!;
              return AgroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_getWeatherIcon(report.condition), size: 48, color: scheme.primary),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                report.location,
                                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                report.condition,
                                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Temperature',
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            Text(
                              '${report.temperature.toStringAsFixed(1)}°C',
                              style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Rain Probability',
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            Text(
                              report.rainForecast,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: scheme.secondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 36),
                    Row(
                      children: [
                        Icon(Icons.water_drop_outlined, size: 20, color: scheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Humidity: ${report.humidity}%',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withAlpha(76),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.wb_incandescent_outlined, size: 18, color: scheme.primary),
                              const SizedBox(width: 6),
                              Text(
                                'Farming Advisory',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            report.advisory,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _getWeatherIcon(String condition) {
    final cond = condition.toLowerCase();
    if (cond.contains('clear')) return Icons.wb_sunny_outlined;
    if (cond.contains('cloudy') || cond.contains('overcast')) return Icons.cloud_queue;
    if (cond.contains('rain') || cond.contains('drizzle')) return Icons.umbrella_outlined;
    if (cond.contains('shower')) return Icons.grain_outlined;
    if (cond.contains('thunderstorm')) return Icons.thunderstorm_outlined;
    if (cond.contains('fog')) return Icons.blur_on;
    return Icons.wb_cloudy_outlined;
  }
}
