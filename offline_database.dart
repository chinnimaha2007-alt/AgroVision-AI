import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class OfflineDatabase {
  static final OfflineDatabase instance = OfflineDatabase._init();
  static Database? _database;

  OfflineDatabase._init();
  factory OfflineDatabase() => instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('agrovision.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await _createCacheTables(db);
    await _seedInitialData(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createCacheTables(db);
      await _seedInitialData(db);
    }
  }

  Future<void> _createCacheTables(Database db) async {
    await db.execute('''
      CREATE TABLE farming_tips(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE offline_diseases(
        id TEXT PRIMARY KEY,
        diseaseName TEXT NOT NULL,
        symptoms TEXT NOT NULL,
        prevention TEXT NOT NULL,
        treatment TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE weather_cache(
        city TEXT PRIMARY KEY,
        temp REAL NOT NULL,
        condition TEXT NOT NULL,
        humidity INTEGER NOT NULL,
        advisory TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE market_cache(
        id TEXT PRIMARY KEY,
        crop TEXT NOT NULL,
        market TEXT NOT NULL,
        price INTEGER NOT NULL,
        trend TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedInitialData(Database db) async {
    // Seed offline diseases
    final diseases = [
      {
        'id': 'd1',
        'diseaseName': 'Tomato Early Blight',
        'symptoms': 'Dark spots with concentric rings on older leaves, yellow halo.',
        'prevention': 'Rotate crops, avoid overhead watering, clear crop debris.',
        'treatment': 'Apply copper-based fungicides, prune lower infected leaves.'
      },
      {
        'id': 'd2',
        'diseaseName': 'Rice Blast',
        'symptoms': 'Spindle-shaped lesions on leaves with grey centers and brown borders.',
        'prevention': 'Use resistant seed varieties, avoid excessive nitrogen fertilizers.',
        'treatment': 'Apply tricyclazole or validamycin spray when spots appear.'
      },
      {
        'id': 'd3',
        'diseaseName': 'Cotton Bollworm',
        'symptoms': 'Holes bored into bolls and buds, presence of larvae feeding inside.',
        'prevention': 'Plant Bt cotton, install pheromone traps, grow border crops.',
        'treatment': 'Spray neem oil or spinosad solution in evening hours.'
      }
    ];
    for (final d in diseases) {
      await db.insert('offline_diseases', d, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    // Seed farming tips
    final tips = [
      {
        'id': 't1',
        'title': 'Soil Preparation',
        'content': 'Deep summer ploughing exposes crop pests and weed seeds to solar heat, reducing soil-borne infections.',
        'category': 'General'
      },
      {
        'id': 't2',
        'title': 'Irrigation Trick',
        'content': 'Irrigate during morning hours to reduce evaporation losses and prevent fungal diseases on wet foliage.',
        'category': 'Water Management'
      },
      {
        'id': 't3',
        'title': 'Fertilizer Timing',
        'content': 'Apply nitrogenous fertilizers when the soil is moist. Split applications into 3 doses for optimal absorption.',
        'category': 'Fertilizers'
      }
    ];
    for (final t in tips) {
      await db.insert('farming_tips', t, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // --- Helper Methods ---

  // Farming Tips
  Future<void> saveFarmingTip(Map<String, dynamic> tip) async {
    final db = await database;
    await db.insert('farming_tips', tip, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getFarmingTips() async {
    final db = await database;
    return await db.query('farming_tips');
  }

  // Offline Diseases
  Future<void> saveDiseaseInfo(Map<String, dynamic> disease) async {
    final db = await database;
    await db.insert('offline_diseases', disease, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getDiseaseInfo(String diseaseName) async {
    final db = await database;
    final results = await db.query(
      'offline_diseases',
      where: 'diseaseName LIKE ?',
      whereArgs: ['%$diseaseName%'],
    );
    if (results.isNotEmpty) return results.first;
    return null;
  }

  // Weather Cache
  Future<void> saveWeatherCache(String city, Map<String, dynamic> weather) async {
    final db = await database;
    await db.insert('weather_cache', {
      'city': city.toLowerCase(),
      'temp': weather['temp'],
      'condition': weather['condition'],
      'humidity': weather['humidity'],
      'advisory': weather['advisory'],
      'updatedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getWeatherCache(String city) async {
    final db = await database;
    final results = await db.query(
      'weather_cache',
      where: 'city = ?',
      whereArgs: [city.toLowerCase()],
    );
    if (results.isNotEmpty) return results.first;
    return null;
  }

  // Market Cache
  Future<void> saveMarketPrices(List<Map<String, dynamic>> prices) async {
    final db = await database;
    final batch = db.batch();
    for (final price in prices) {
      batch.insert('market_cache', {
        'id': '${price['crop']}_${price['market']}'.toLowerCase(),
        'crop': price['crop'],
        'market': price['market'],
        'price': price['price'],
        'trend': price['trend'],
        'updatedAt': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getMarketPrices() async {
    final db = await database;
    return await db.query('market_cache');
  }
}
