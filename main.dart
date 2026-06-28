import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'localization/app_localizations.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/disease_scan_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/market_screen.dart';
import 'screens/schemes_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/weather_screen.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';
import 'services/weather_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  final storage = StorageService();
  await storage.init();
  runApp(AgroVisionApp(storageService: storage));
}

class AgroVisionApp extends StatefulWidget {
  const AgroVisionApp({super.key, required this.storageService});

  final StorageService storageService;

  @override
  State<AgroVisionApp> createState() => _AgroVisionAppState();
}

class _AgroVisionAppState extends State<AgroVisionApp> {
  Locale _locale = const Locale('en');

  void _setLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: widget.storageService),
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => AiService()),
        Provider(create: (_) => WeatherService()),
      ],
      child: MaterialApp(
        title: 'AgroVision AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        initialRoute: SplashScreen.route,
        routes: {
          SplashScreen.route: (_) => const SplashScreen(),
          LoginScreen.route: (_) => LoginScreen(onLocaleChanged: _setLocale),
          SignupScreen.route: (_) => SignupScreen(onLocaleChanged: _setLocale),
          HomeScreen.route: (_) => const HomeScreen(),
          AiChatScreen.route: (_) => const AiChatScreen(),
          DiseaseScanScreen.route: (_) => const DiseaseScanScreen(),
          WeatherScreen.route: (_) => const WeatherScreen(),
          MarketScreen.route: (_) => const MarketScreen(),
          SchemesScreen.route: (_) => const SchemesScreen(),
        },
      ),
    );
  }
}
