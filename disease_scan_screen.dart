import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/crop_scan_result.dart';
import '../services/ai_service.dart';
import '../widgets/agro_card.dart';

class DiseaseScanScreen extends StatefulWidget {
  const DiseaseScanScreen({super.key, this.showAppBar = true});

  static const route = '/scan';
  final bool showAppBar;

  @override
  State<DiseaseScanScreen> createState() => _DiseaseScanScreenState();
}

class _DiseaseScanScreenState extends State<DiseaseScanScreen> {
  final _picker = ImagePicker();
  final FlutterTts _tts = FlutterTts();
  File? _image;
  CropScanResult? _result;
  bool _isScanning = false;
  bool _isSpeaking = false;

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final aiService = context.read<AiService>();
    final lang = Localizations.localeOf(context).languageCode;

    await _tts.stop();
    setState(() {
      _isSpeaking = false;
    });

    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    final image = File(picked.path);
    setState(() {
      _image = image;
      _result = null;
      _isScanning = true;
    });
    
    final result = await aiService.analyzeCropImage(image, languageCode: lang);
    
    if (!mounted) return;
    setState(() {
      _result = result;
      _isScanning = false;
    });
  }

  Future<void> _explainByVoice() async {
    if (_result == null || !_result!.isIdentified) return;

    if (_isSpeaking) {
      await _tts.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    final lang = Localizations.localeOf(context).languageCode;
    String ttsLocale = lang == 'hi' ? 'hi-IN' : (lang == 'te' ? 'te-IN' : 'en-IN');
    
    String textToSpeak = '';
    
    final isHealthy = _result!.status.toLowerCase() == 'healthy';
    
    if (lang == 'hi') {
      if (isHealthy) {
        textToSpeak = 
            'पौधे का नाम: ${_result!.plantName}। वैज्ञानिक नाम: ${_result!.scientificName}। यह पौधा स्वस्थ है। '
            'देखभाल निर्देश: ${_result!.careInstructions}। '
            'पानी देने की सलाह: ${_result!.wateringAdvice}। '
            'उर्वरक सुझाव: ${_result!.fertilizerSuggestions}। '
            'धूप की आवश्यकता: ${_result!.sunlightRequirements}।';
      } else {
        textToSpeak = 
            'पौधे का नाम: ${_result!.plantName}। वैज्ञानिक नाम: ${_result!.scientificName}। रोग की स्थिति: रोगग्रस्त। '
            'रोग का नाम: ${_result!.diseaseName}। '
            'लक्षण: ${_result!.symptoms}। '
            'कारण: ${_result!.causes}। '
            'बचाव: ${_result!.prevention}। '
            'उपचार: ${_result!.treatment}। '
            'जैविक उपचार: ${_result!.organicTreatment}। '
            'देखभाल निर्देश: ${_result!.careInstructions}। '
            'पानी देने की सलाह: ${_result!.wateringAdvice}। '
            'धूप की आवश्यकता: ${_result!.sunlightRequirements}।';
      }
    } else if (lang == 'te') {
      if (isHealthy) {
        textToSpeak = 
            'మొక్క పేరు: ${_result!.plantName}। శాస్త్రీయ నామం: ${_result!.scientificName}। ఈ మొక్క ఆరోగ్యంగా ఉంది। '
            'సంరక్షణ సూచనలు: ${_result!.careInstructions}। '
            'నీటి యాజమాన్యం: ${_result!.wateringAdvice}। '
            'ఎరువుల వాడకం: ${_result!.fertilizerSuggestions}। '
            'సూర్యరశ్మి అవసరం: ${_result!.sunlightRequirements}।';
      } else {
        textToSpeak = 
            'మొక్క పేరు: ${_result!.plantName}। శాస్త్రీయ నామం: ${_result!.scientificName}। మొక్క వ్యాధిగ్రస్తమైనది। '
            'వ్యాధి పేరు: ${_result!.diseaseName}। '
            'లక్షణాలు: ${_result!.symptoms}। '
            'కారణాలు: ${_result!.causes}। '
            'నివారణ చర్యలు: ${_result!.prevention}। '
            'చికిత్స: ${_result!.treatment}। '
            'సేంద్రియ చికిత్స: ${_result!.organicTreatment}। '
            'సంరక్షణ సూచనలు: ${_result!.careInstructions}। '
            'నీటి యాజమాన్యం: ${_result!.wateringAdvice}। '
            'సూర్యరశ్మి అవసరం: ${_result!.sunlightRequirements}।';
      }
    } else {
      if (isHealthy) {
        textToSpeak = 
            'Plant identified is ${_result!.plantName}, scientific name is ${_result!.scientificName}. The plant is healthy. '
            'General care: ${_result!.careInstructions}. '
            'Watering: ${_result!.wateringAdvice}. '
            'Fertilizer: ${_result!.fertilizerSuggestions}. '
            'Sunlight requirements: ${_result!.sunlightRequirements}.';
      } else {
        textToSpeak = 
            'Plant identified is ${_result!.plantName}, scientific name is ${_result!.scientificName}. The plant status is diseased. '
            'Disease name: ${_result!.diseaseName}. '
            'Symptoms: ${_result!.symptoms}. '
            'Causes: ${_result!.causes}. '
            'Prevention: ${_result!.prevention}. '
            'Chemical treatment: ${_result!.treatment}. '
            'Organic treatment: ${_result!.organicTreatment}. '
            'General care: ${_result!.careInstructions}. '
            'Watering: ${_result!.wateringAdvice}. '
            'Sunlight requirements: ${_result!.sunlightRequirements}.';
      }
    }

    setState(() => _isSpeaking = true);
    await _tts.setLanguage(ttsLocale);
    await _tts.setSpeechRate(0.85);
    await _tts.speak(textToSpeak);

    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final body = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'AI Plant Scanner & Diagnostics',
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Capture a plant leaf, fruit, flower, or tree to identify the plant, analyze its health condition, and receive a care guide.',
        ),
        const SizedBox(height: 16),
        Container(
          height: 240,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant.withAlpha(127)),
          ),
          clipBehavior: Clip.antiAlias,
          child: _image == null
              ? const Center(child: Icon(Icons.add_a_photo_outlined, size: 54))
              : Image.file(_image!, fit: BoxFit.cover),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_isScanning)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 10),
                  Text('AI is identifying the plant & diagnosing symptoms...', style: TextStyle(fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ),
        if (_result != null) ...[
          if (!_result!.isIdentified)
            AgroCard(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: scheme.error, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Identification Failed',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: scheme.error),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _result!.errorExplanation,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                // Main diagnostic summary card
                AgroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _result!.plantName,
                                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  _result!.scientificName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontStyle: FontStyle.italic,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _explainByVoice,
                            icon: Icon(_isSpeaking ? Icons.volume_off : Icons.volume_up),
                            tooltip: 'Explain report by Voice',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildStatusBadge(scheme, _result!.status),
                          const SizedBox(width: 10),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: _result!.confidence,
                              backgroundColor: scheme.surfaceContainerHighest,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('${(_result!.confidence * 100).round()}% Match'),
                        ],
                      ),
                      
                      if (_result!.status.toLowerCase() != 'healthy') ...[
                        const Divider(height: 24),
                        _buildReportSection(theme, scheme, 'Disease Name', _result!.diseaseName, Icons.bug_report_outlined),
                        const SizedBox(height: 12),
                        _buildReportSection(theme, scheme, 'Symptoms', _result!.symptoms, Icons.sick_outlined),
                        const SizedBox(height: 12),
                        _buildReportSection(theme, scheme, 'Causes', _result!.causes, Icons.help_outline),
                        const SizedBox(height: 12),
                        _buildReportSection(theme, scheme, 'Prevention', _result!.prevention, Icons.shield_outlined),
                        const SizedBox(height: 12),
                        _buildReportSection(theme, scheme, 'Chemical/Standard Treatment', _result!.treatment, Icons.healing_outlined),
                        const SizedBox(height: 12),
                        _buildReportSection(theme, scheme, 'Organic/Natural Treatment', _result!.organicTreatment, Icons.nature_people_outlined),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Plant care & requirements card
                AgroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'General Plant Care Guide',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const Divider(height: 24),
                      _buildReportSection(theme, scheme, 'Care Instructions', _result!.careInstructions, Icons.info_outline),
                      const SizedBox(height: 12),
                      _buildReportSection(theme, scheme, 'Watering Advice', _result!.wateringAdvice, Icons.water_drop_outlined),
                      const SizedBox(height: 12),
                      _buildReportSection(theme, scheme, 'Fertilizer suggestions', _result!.fertilizerSuggestions, Icons.grass_outlined),
                      const SizedBox(height: 12),
                      _buildReportSection(theme, scheme, 'Sunlight requirements', _result!.sunlightRequirements, Icons.wb_sunny_outlined),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
        ],
      ],
    );
    
    if (!widget.showAppBar) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Plant Diagnosis')),
      body: body,
    );
  }

  Widget _buildStatusBadge(ColorScheme scheme, String status) {
    final isHealthy = status.toLowerCase() == 'healthy';
    final bgColor = isHealthy ? Colors.green.shade100 : Colors.red.shade100;
    final fgColor = isHealthy ? Colors.green.shade800 : Colors.red.shade800;
    final icon = isHealthy ? Icons.check_circle_outline : Icons.error_outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fgColor),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: fgColor),
          ),
        ],
      ),
    );
  }

  Widget _buildReportSection(ThemeData theme, ColorScheme scheme, String title, String content, IconData icon) {
    if (content.isEmpty || content == 'N/A') return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 6),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: scheme.primary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Text(
            content,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
