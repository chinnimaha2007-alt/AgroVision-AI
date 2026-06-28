import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/ai_service.dart';

class VoiceAssistantWidget extends StatefulWidget {
  const VoiceAssistantWidget({super.key});

  @override
  State<VoiceAssistantWidget> createState() => _VoiceAssistantWidgetState();
}

enum VoiceState { idle, listening, processing, speaking }

class _VoiceAssistantWidgetState extends State<VoiceAssistantWidget>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  VoiceState _state = VoiceState.idle;
  String _recognizedText = '';
  String _aiReply = '';
  String _selectedLang = 'en';

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (['en', 'hi', 'te'].contains(locale)) {
      _selectedLang = locale;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  String _getSpeechLocale(String code) {
    return switch (code) {
      'hi' => 'hi_IN',
      'te' => 'te_IN',
      _ => 'en_IN',
    };
  }

  String _getTtsLocale(String code) {
    return switch (code) {
      'hi' => 'hi-IN',
      'te' => 'te-IN',
      _ => 'en-IN',
    };
  }

  Future<void> _startListening() async {
    await _tts.stop();
    final available = await _speech.initialize(
      onError: (val) => setState(() => _state = VoiceState.idle),
      onStatus: (val) {
        if (val == 'notListening' && _state == VoiceState.listening) {
          if (_recognizedText.isNotEmpty) {
            _processVoiceQuery(_recognizedText);
          } else {
            setState(() => _state = VoiceState.idle);
          }
        }
      },
    );

    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition is not available.')),
        );
      }
      return;
    }

    setState(() {
      _state = VoiceState.listening;
      _recognizedText = '';
      _aiReply = '';
    });

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: _getSpeechLocale(_selectedLang),
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (result) {
        setState(() {
          _recognizedText = result.recognizedWords;
        });
        if (result.finalResult && _recognizedText.isNotEmpty) {
          _processVoiceQuery(_recognizedText);
        }
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _state = VoiceState.idle);
  }

  Future<void> _processVoiceQuery(String query) async {
    if (_state == VoiceState.processing) return;
    setState(() {
      _state = VoiceState.processing;
    });

    final aiService = context.read<AiService>();
    final reply = await aiService.ask(query, languageCode: _selectedLang);

    if (!mounted) return;

    setState(() {
      _aiReply = reply;
      _state = VoiceState.speaking;
    });

    await _tts.setLanguage(_getTtsLocale(_selectedLang));
    await _tts.setSpeechRate(0.85);
    await _tts.speak(reply);

    _tts.setCompletionHandler(() {
      if (mounted && _state == VoiceState.speaking) {
        setState(() {
          _state = VoiceState.idle;
        });
      }
    });
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    setState(() => _state = VoiceState.idle);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.onSurfaceVariant.withAlpha(102),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'AgroVision Voice Assistant',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'en', label: Text('English')),
              ButtonSegment(value: 'hi', label: Text('हिन्दी')),
              ButtonSegment(value: 'te', label: Text('తెలుగు')),
            ],
            selected: {_selectedLang},
            onSelectionChanged: (value) {
              setState(() {
                _selectedLang = value.first;
              });
              _stopSpeaking();
            },
          ),
          const SizedBox(height: 24),

          Center(child: _buildStateView(scheme, theme)),

          const SizedBox(height: 20),

          if (_recognizedText.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withAlpha(76),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.face, color: scheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _recognizedText,
                      style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          if (_aiReply.isNotEmpty) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withAlpha(102),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.eco, color: scheme.secondary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _aiReply,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildStateView(ColorScheme scheme, ThemeData theme) {
    switch (_state) {
      case VoiceState.listening:
        return Column(
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final alphaValue = (76 + 76 * _pulseController.value).round();
                return Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: scheme.errorContainer.withAlpha(alphaValue),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: IconButton.filled(
                      onPressed: _stopListening,
                      icon: const Icon(Icons.mic, size: 36),
                      style: IconButton.styleFrom(backgroundColor: scheme.error),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Text('Listening to you...', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error, fontWeight: FontWeight.w600)),
          ],
        );

      case VoiceState.processing:
        return Column(
          children: [
            const SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(strokeWidth: 4),
            ),
            const SizedBox(height: 16),
            Text('Processing query...', style: theme.textTheme.bodyMedium),
          ],
        );

      case VoiceState.speaking:
        return Column(
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final alphaValue = (76 + 76 * _pulseController.value).round();
                return Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withAlpha(alphaValue),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: IconButton.filled(
                      onPressed: _stopSpeaking,
                      icon: const Icon(Icons.volume_up, size: 36),
                      style: IconButton.styleFrom(backgroundColor: scheme.primary),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Text('Speaking response...', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600)),
          ],
        );

      case VoiceState.idle:
        return Column(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: IconButton(
                  onPressed: _startListening,
                  icon: Icon(Icons.mic_none, size: 36, color: scheme.onPrimaryContainer),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('Tap microphone and ask crop help', style: theme.textTheme.bodyMedium),
          ],
        );
    }
  }
}
