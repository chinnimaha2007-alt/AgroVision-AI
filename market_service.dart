import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../database/offline_database.dart';
import '../models/market_price.dart';

class MarketService {
  final OfflineDatabase _db = OfflineDatabase();

  static const List<MarketPrice> _defaultPrices = [
    MarketPrice(crop: 'Paddy', market: 'Hyderabad', pricePerQuintal: 2320, trend: 'Stable'),
    MarketPrice(crop: 'Cotton', market: 'Warangal', pricePerQuintal: 7100, trend: 'Up'),
    MarketPrice(crop: 'Chilli', market: 'Guntur', pricePerQuintal: 12800, trend: 'Volatile'),
    MarketPrice(crop: 'Maize', market: 'Nizamabad', pricePerQuintal: 2140, trend: 'Down'),
    MarketPrice(crop: 'Wheat', market: 'Bhopal', pricePerQuintal: 2400, trend: 'Up'),
    MarketPrice(crop: 'Soyabean', market: 'Indore', pricePerQuintal: 4600, trend: 'Stable'),
  ];

  Future<List<MarketPrice>> getPrices({String? query}) async {
    final connectivity = await Connectivity().checkConnectivity();
    final isOffline = connectivity.contains(ConnectivityResult.none);

    List<MarketPrice> prices = [];

    if (!isOffline) {
      final apiKey = dotenv.maybeGet('MARKET_API_KEY');
      final baseUrl = dotenv.maybeGet('MARKET_API_BASE_URL');

      if (apiKey != null && apiKey.isNotEmpty && baseUrl != null && baseUrl.isNotEmpty) {
        try {
          final res = await http.get(Uri.parse('$baseUrl/prices?key=$apiKey')).timeout(const Duration(seconds: 5));
          if (res.statusCode == 200) {
            final List data = jsonDecode(res.body);
            prices = data.map((e) => MarketPrice(
              crop: e['crop'] ?? '',
              market: e['market'] ?? '',
              pricePerQuintal: e['pricePerQuintal'] ?? 0,
              trend: e['trend'] ?? 'Stable',
            )).toList();

            // Cache to SQLite
            await _db.saveMarketPrices(prices.map((p) => {
              'crop': p.crop,
              'market': p.market,
              'price': p.pricePerQuintal,
              'trend': p.trend,
            }).toList());
          }
        } catch (_) {
          // Fall back to SQLite cache
        }
      }
    }

    // Fall back to SQLite cache if empty
    if (prices.isEmpty) {
      final cached = await _db.getMarketPrices();
      if (cached.isNotEmpty) {
        prices = cached.map((e) => MarketPrice(
          crop: e['crop'] ?? '',
          market: e['market'] ?? '',
          pricePerQuintal: e['price'] ?? 0,
          trend: e['trend'] ?? 'Stable',
        )).toList();
      } else {
        // Seed defaults
        prices = _defaultPrices;
        await _db.saveMarketPrices(_defaultPrices.map((p) => {
          'crop': p.crop,
          'market': p.market,
          'price': p.pricePerQuintal,
          'trend': p.trend,
        }).toList());
      }
    }

    if (query != null && query.isNotEmpty) {
      final q = query.toLowerCase();
      return prices.where((p) =>
        p.crop.toLowerCase().contains(q) ||
        p.market.toLowerCase().contains(q)
      ).toList();
    }

    return prices;
  }
}
