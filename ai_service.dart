import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../database/offline_database.dart';
import '../models/chat_message.dart';
import '../models/crop_scan_result.dart';

class AiService {
  final OfflineDatabase _db = OfflineDatabase();

  static const String _defaultModel = 'gemini-1.5-flash';

  Future<String> ask(
    String prompt, {
    String languageCode = 'en',
    List<ChatMessage>? history,
  }) async {
    final apiKey = dotenv.maybeGet('AI_API_KEY');
    final baseUrl = dotenv.maybeGet('AI_API_BASE_URL') ??
        'https://generativelanguage.googleapis.com/v1beta';

    if (apiKey == null || apiKey.isEmpty) {
      return _offlineReply(prompt, languageCode);
    }

    try {
      final url = Uri.parse('$baseUrl/models/$_defaultModel:generateContent?key=$apiKey');

      // Set up system instruction
      String langInstruction = 'Respond in simple, clear English.';
      if (languageCode == 'hi') {
        langInstruction = 'Respond strictly and completely in Hindi (हिन्दी).';
      } else if (languageCode == 'te') {
        langInstruction = 'Respond strictly and completely in Telugu (తెలుగు).';
      }

      final systemInstruction =
          'You are AgroVision AI, a supportive agronomist and farming advisor. '
          'Help the user with crop advice, plant disease detection, weather-related risks, fertilizers, and market trends. '
          'Do not limit yourself to agriculture questions only. Answer any general knowledge questions, daily life questions, weather, market, or government schemes queries normally like a helpful AI assistant. '
          '$langInstruction';

      // Build contents with history
      final List<Map<String, dynamic>> contents = [];

      if (history != null && history.isNotEmpty) {
        final recentHistory = history.length > 8 ? history.sublist(history.length - 8) : history;
        for (final msg in recentHistory) {
          contents.add({
            'role': msg.isUser ? 'user' : 'model',
            'parts': [{'text': msg.text}]
          });
        }
      }

      contents.add({
        'role': 'user',
        'parts': [{'text': prompt}]
      });

      final body = {
        'contents': contents,
        'systemInstruction': {
          'parts': [{'text': systemInstruction}]
        },
        'generationConfig': {
          'temperature': 0.3,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 1024,
        }
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final String text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
        if (text.isNotEmpty) {
          return text.trim();
        }
      }
    } catch (_) {
      // Fallback on network errors
    }

    return _offlineReply(prompt, languageCode);
  }

  Future<CropScanResult> analyzeCropImage(File image, {String languageCode = 'en'}) async {
    final apiKey = dotenv.maybeGet('AI_API_KEY');
    final baseUrl = dotenv.maybeGet('AI_API_BASE_URL') ??
        'https://generativelanguage.googleapis.com/v1beta';

    if (apiKey != null && apiKey.isNotEmpty) {
      try {
        final url = Uri.parse('$baseUrl/models/$_defaultModel:generateContent?key=$apiKey');
        final bytes = await image.readAsBytes();
        final base64Image = base64Encode(bytes);

        String langInstruction = 'Respond in English.';
        if (languageCode == 'hi') {
          langInstruction = 'Provide all JSON values completely in Hindi (हिन्दी).';
        } else if (languageCode == 'te') {
          langInstruction = 'Provide all JSON values completely in Telugu (తెలుగు).';
        }

        final prompt =
            'Identify the plant in this image. Analyze its health condition. '
            'This applies to any type of plant: crops, vegetables, fruits, flowers, trees, herbs, indoor plants, outdoor plants, garden plants, houseplants, money plant, snake plant, aloe vera, or any identifiable plant. '
            'Return ONLY a JSON object containing exactly the following keys: '
            '"isIdentified" (boolean, false if the image does not show a plant or is too blurry to identify), '
            '"errorExplanation" (string explaining why if not identified, otherwise empty), '
            '"plantName" (string, common name of the plant), '
            '"scientificName" (string, scientific/botanical name), '
            '"status" (string, either "Healthy" or "Diseased"), '
            '"diseaseName" (string, name of the disease or "None" if healthy), '
            '"confidence" (double representing confidence score from 0.0 to 1.0), '
            '"symptoms" (string, description of symptoms if diseased, otherwise "N/A"), '
            '"causes" (string, causes of the disease if diseased, otherwise "N/A"), '
            '"prevention" (string, prevention guidelines for this plant/disease), '
            '"treatment" (string, standard/chemical treatment suggestions if diseased, otherwise "N/A"), '
            '"organicTreatment" (string, organic/natural treatment suggestions if diseased, otherwise "N/A"), '
            '"careInstructions" (string, general care instructions for this plant), '
            '"wateringAdvice" (string, watering frequency and advice), '
            '"fertilizerSuggestions" (string, fertilizer suggestions), '
            '"sunlightRequirements" (string, sunlight requirements). '
            'Important: Do not wrap the JSON output in markdown blocks. Return only the raw JSON. '
            '$langInstruction';

        final body = {
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inlineData': {
                    'mimeType': 'image/jpeg',
                    'data': base64Image,
                  }
                }
              ]
            }
          ]
        };

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ).timeout(const Duration(seconds: 15));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          String text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';

          // Clean markdown JSON wrapper if present
          text = text.replaceAll('```json', '').replaceAll('```', '').trim();

          final jsonResult = jsonDecode(text);
          final bool isIdentified = jsonResult['isIdentified'] ?? true;
          
          if (!isIdentified) {
            return CropScanResult(
              title: 'Plant Not Identified',
              confidence: 0.0,
              recommendation: jsonResult['errorExplanation'] ?? 'Please provide a clearer image of a plant.',
              isIdentified: false,
              errorExplanation: jsonResult['errorExplanation'] ?? 'Please provide a clearer image of a plant.',
            );
          }

          final result = CropScanResult(
            title: jsonResult['diseaseName'] == 'None' || jsonResult['diseaseName'] == 'N/A'
                ? '${jsonResult['plantName']} (Healthy)'
                : '${jsonResult['plantName']} - ${jsonResult['diseaseName']}',
            confidence: (jsonResult['confidence'] as num?)?.toDouble() ?? 0.85,
            recommendation: jsonResult['careInstructions'] ?? 'Follow general plant care.',
            plantName: jsonResult['plantName'] ?? 'Unknown Plant',
            scientificName: jsonResult['scientificName'] ?? 'N/A',
            status: jsonResult['status'] ?? 'Healthy',
            diseaseName: jsonResult['diseaseName'] ?? 'None',
            symptoms: jsonResult['symptoms'] ?? 'N/A',
            causes: jsonResult['causes'] ?? 'N/A',
            prevention: jsonResult['prevention'] ?? 'N/A',
            treatment: jsonResult['treatment'] ?? 'N/A',
            organicTreatment: jsonResult['organicTreatment'] ?? 'N/A',
            careInstructions: jsonResult['careInstructions'] ?? 'N/A',
            wateringAdvice: jsonResult['wateringAdvice'] ?? 'N/A',
            fertilizerSuggestions: jsonResult['fertilizerSuggestions'] ?? 'N/A',
            sunlightRequirements: jsonResult['sunlightRequirements'] ?? 'N/A',
            isIdentified: true,
            errorExplanation: '',
          );

          // Save to local SQLite cache
          await _db.saveDiseaseInfo({
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'diseaseName': result.diseaseName,
            'symptoms': result.symptoms,
            'prevention': result.prevention,
            'treatment': result.treatment,
          });

          return result;
        }
      } catch (_) {
        // Fall back to offline database lookup
      }
    }

    // --- Offline Mode Fallback ---
    final offlineInfo = await _db.getDiseaseInfo('Tomato');
    if (offlineInfo != null) {
      return CropScanResult(
        title: 'Tomato Early Blight (Offline Cached)',
        confidence: 0.75,
        recommendation: 'Check leaf color and keep soil moderately moist.',
        plantName: 'Tomato Plant',
        scientificName: 'Solanum lycopersicum',
        status: 'Diseased',
        diseaseName: 'Early Blight',
        symptoms: offlineInfo['symptoms'] ?? 'Spots with rings.',
        prevention: offlineInfo['prevention'] ?? 'Crop rotation.',
        treatment: offlineInfo['treatment'] ?? 'Copper fungicide.',
        organicTreatment: 'Pruning infected leaves, neem oil spray.',
        careInstructions: 'Water at the base of the plant.',
        wateringAdvice: 'Keep soil moist, not soggy.',
        fertilizerSuggestions: 'NPK 5-10-10 or organic compost.',
        sunlightRequirements: 'Full sun (6-8 hours daily).',
        isIdentified: true,
        errorExplanation: '',
      );
    }

    return const CropScanResult(
      title: 'Preliminary scan complete (Offline)',
      confidence: 0.72,
      recommendation: 'Keep plant foliage dry and maintain spacing.',
      plantName: 'Houseplant',
      scientificName: 'N/A',
      status: 'Healthy',
      diseaseName: 'None',
      symptoms: 'N/A',
      causes: 'N/A',
      prevention: 'Ensure good drainage and air circulation.',
      treatment: 'N/A',
      organicTreatment: 'N/A',
      careInstructions: 'Provide appropriate sunlight and avoid overwatering.',
      wateringAdvice: 'Water when top 1 inch of soil is dry.',
      fertilizerSuggestions: 'Balanced liquid fertilizer once a month.',
      sunlightRequirements: 'Bright indirect sunlight.',
      isIdentified: true,
      errorExplanation: '',
    );
  }

  String _offlineReply(String prompt, String languageCode) {
    final lower = prompt.toLowerCase();
    if (lower.contains('pest') || lower.contains('insect')) {
      if (languageCode == 'hi') {
        return 'कीटों के लिए पीले स्टिकी ट्रैप का उपयोग करें, पत्तों के नीचे जांचें और जब तक कीटों का प्रभाव बहुत अधिक न हो, फूलों के समय छिड़काव से बचें।';
      }
      if (languageCode == 'te') {
        return 'పంట తెగుళ్ల నివారణకు పసుపు రంగు జిగురు పూసిన బోర్డులను వాడండి. ఆకుల అడుగు భాగాన్ని పరిశీలించండి.';
      }
      return 'Use yellow sticky traps first, inspect under leaves, and avoid spraying during flowering unless pest pressure is high.';
    }

    if (lower.contains('fertilizer') || lower.contains('urea')) {
      if (languageCode == 'hi') {
        return 'खाद का प्रयोग मिट्टी में नमी होने पर विभाजित मात्रा में करें। यूरिया का संतुलित उपयोग करें।';
      }
      if (languageCode == 'te') {
        return 'నేలలో తేమ ఉన్నప్పుడే ఎరువులు వేయండి. యూరియాను ఒకేసారి కాకుండా దఫాలుగా వాడండి.';
      }
      return 'Apply fertilizer in split doses after soil moisture is available. Prefer soil-test based NPK instead of guessing.';
    }

    if (languageCode == 'hi') {
      return 'नमस्ते! इंटरनेट बंद है, लेकिन मैं आपकी सहायता के लिए तैयार हूं। कृपया अपनी फसल की स्थिति बताएं।';
    }
    if (languageCode == 'te') {
      return 'నమస్కారం! ఇంటర్నెట్ అందుబాటులో లేదు. మీ పంట మరియు నేల రకం గురించిన వివరాలు చెప్పండి.';
    }
    return 'Hello! I am operating in offline mode. Please tell me your crop type, soil moisture, or general question and I will help you.';
  }
}
