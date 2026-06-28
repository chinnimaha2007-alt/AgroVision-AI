class WeatherReport {
  const WeatherReport({
    required this.location,
    required this.temperature,
    required this.condition,
    required this.humidity,
    required this.advisory,
    this.rainForecast = '0%',
  });

  final String location;
  final double temperature;
  final String condition;
  final int humidity;
  final String advisory;
  final String rainForecast;
}
