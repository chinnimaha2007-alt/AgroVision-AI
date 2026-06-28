import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/chat_message.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.showAppBar = true});

  static const route = '/ai';
  final bool showAppBar;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final List<ChatMessage> _messages = [];
  bool _isListening = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _messages.addAll(context.read<StorageService>().loadMessages());
    if (_messages.isEmpty) {
      _messages.add(
        ChatMessage(
          text: 'Ask me about pests, fertilizer, weather risk, or crop planning.',
          isUser: false,
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    final languageCode = Localizations.localeOf(context).languageCode;
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' && mounted) {
          setState(() => _isListening = false);
        }
      },
    );
    if (!available) return;
    setState(() => _isListening = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(localeId: _speechLocale(languageCode)),
      onResult: (result) async {
        setState(() {
          _controller.text = result.recognizedWords;
        });
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          final queryText = result.recognizedWords.trim();
          _controller.clear();
          await _sendFromSpeech(queryText);
        }
      },
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;
    _controller.clear();
    await _sendFromSpeech(text);
  }

  Future<void> _sendFromSpeech(String text) async {
    if (_isSending) return;
    final storage = context.read<StorageService>();
    final aiService = context.read<AiService>();
    final languageCode = Localizations.localeOf(context).languageCode;

    final userMessage = ChatMessage(
      text: text,
      isUser: true,
      createdAt: DateTime.now(),
    );
    setState(() {
      _messages.add(userMessage);
      _isSending = true;
    });
    await storage.saveMessage(userMessage);

    // Pass full message history context
    final reply = await aiService.ask(
      text,
      languageCode: languageCode,
      history: _messages.sublist(0, _messages.length - 1),
    );
    
    final aiMessage = ChatMessage(
      text: reply,
      isUser: false,
      createdAt: DateTime.now(),
    );
    await storage.saveMessage(aiMessage);
    
    if (!mounted) return;
    setState(() {
      _messages.add(aiMessage);
      _isSending = false;
    });

    // Automatically speak the response
    await _speakMessage(reply, languageCode);
  }

  Future<void> _speakMessage(String text, String langCode) async {
    await _tts.stop();
    await _tts.setLanguage(_ttsLocale(langCode));
    await _tts.setSpeechRate(0.85);
    await _tts.speak(text);
  }

  String _speechLocale(String code) {
    return switch (code) {
      'hi' => 'hi_IN',
      'te' => 'te_IN',
      _ => 'en_IN',
    };
  }

  String _ttsLocale(String code) {
    return switch (code) {
      'hi' => 'hi-IN',
      'te' => 'te-IN',
      _ => 'en-IN',
    };
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    
    final body = Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length + (_isSending ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _messages.length) {
                return const _TypingBubble();
              }
              final msg = _messages[index];
              return _MessageBubble(
                message: msg,
                onSpeak: () => _speakMessage(msg.text, languageCode),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: _isListening ? 'Stop voice input' : 'Voice input',
                  onPressed: _toggleListening,
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Ask AgroVision AI',
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send',
                  onPressed: _isSending ? null : _send,
                  icon: _isSending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (!widget.showAppBar) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Chat')),
      body: body,
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, this.onSpeak});

  final ChatMessage message;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bubble = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: message.isUser ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(message.text),
    );

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (message.isUser) ...[
                Flexible(child: bubble),
              ] else ...[
                Flexible(child: bubble),
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(Icons.volume_up, size: 20, color: scheme.primary),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Listen to message',
                  onPressed: onSpeak,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'AI is thinking...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }
}
