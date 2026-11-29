import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';

import '../../models/chat_message.dart';
import '../../services/chat_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class ChatScreen extends StatefulWidget {
  final String? crop;
  final String? disease;
  final double? confidence;

  const ChatScreen({
    super.key,
    this.crop,
    this.disease,
    this.confidence,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with SingleTickerProviderStateMixin {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();

  bool loading = false;
  bool isListening = false;
  bool isSpeaking = false;
  bool speechAvailable = false;
  bool voiceModeActive = false; // true once the user starts a message by voice
  String liveTranscript = "";

  late final AnimationController pulseController;

  String selectedLanguage = "English";

  final List<ChatMessage> messages = [];

  final List<String> languages = [
    "English",
    "Kannada",
    "Hindi",
    "Tamil",
    "Telugu",
    "Malayalam",
  ];

  // speech_to_text wants locale ids like "kn_IN"; flutter_tts is happy
  // with the same underscore form on both Android and iOS.
  final Map<String, String> localeMap = {
    "English": "en_US",
    "Kannada": "kn_IN",
    "Hindi": "hi_IN",
    "Tamil": "ta_IN",
    "Telugu": "te_IN",
    "Malayalam": "ml_IN",
  };

  final List<String> suggestedQuestions = const [
    "What's causing yellow leaves?",
    "Best fertilizer for tomatoes",
    "How to control pests naturally?",
  ];

  @override
  void initState() {
    super.initState();
    pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    initSpeech();
    initTts();
  }

  @override
  void dispose() {
    pulseController.dispose();
    speech.stop();
    tts.stop();
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> initSpeech() async {
    speechAvailable = await speech.initialize(
      onStatus: _onSpeechStatus,
      onError: (SpeechRecognitionError e) {
        setState(() => isListening = false);
        _showSnack("Couldn't hear that (${e.errorMsg}). Try again.");
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> initTts() async {
    tts.setCompletionHandler(() {
      if (mounted) setState(() => isSpeaking = false);
    });
    tts.setCancelHandler(() {
      if (mounted) setState(() => isSpeaking = false);
    });
    tts.setErrorHandler((msg) {
      if (mounted) setState(() => isSpeaking = false);
    });
  }

  void _onSpeechStatus(String status) {
    // Fires when the platform speech engine stops on its own (silence
    // detected, timeout, etc). We mirror that into our UI state and,
    // if the user was in voice mode, auto-send whatever was captured.
    if (status == 'done' || status == 'notListening') {
      if (isListening) {
        setState(() => isListening = false);
        final text = controller.text.trim();
        if (voiceModeActive && text.isNotEmpty) {
          sendMessage(text);
        }
        voiceModeActive = false;
      }
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void scrollBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> sendMessage([String? text]) async {
    // Block re-entrant sends: if a reply is still in flight (e.g. the
    // Render backend cold-starting and taking 20-50s), a second tap on
    // Send or a second Enter/voice-final-result must not fire another
    // identical request.
    if (loading) return;

    final content = (text ?? controller.text).trim();
    if (content.isEmpty) return;

    // Never let the mic listen to the assistant talking, and never let
    // a stray reply get spoken over a fresh question.
    if (isSpeaking) {
      await tts.stop();
      setState(() => isSpeaking = false);
    }

    setState(() {
      messages.add(ChatMessage(message: content, isUser: true));
      loading = true;
      liveTranscript = "";
    });

    controller.clear();
    scrollBottom();

    try {
      String reply = await ChatService.sendMessage(
        message: content,
        language: selectedLanguage,
        crop: widget.crop,
        disease: widget.disease,
        confidence: widget.confidence,
      );

      if (!mounted) return;
      setState(() {
        messages.add(ChatMessage(message: reply, isUser: false));
      });

      scrollBottom();
      try {
        await speak(reply);
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        messages.add(ChatMessage(
          message: "Error: ${e.toString().replaceFirst('Exception: ', '')}",
          isUser: false,
        ));
      });
    } finally {
      if (mounted) setState(() => loading = false);
      scrollBottom();
    }
  }

  /// Tapping the mic:
  ///  - while the assistant is speaking -> interrupt it (barge-in)
  ///  - while already listening -> stop and send whatever was captured
  ///  - otherwise -> start listening in [selectedLanguage]
  Future<void> onMicTap() async {
    if (isSpeaking) {
      await tts.stop();
      setState(() => isSpeaking = false);
      return;
    }

    if (isListening) {
      await speech.stop();
      setState(() => isListening = false);
      final text = controller.text.trim();
      voiceModeActive = false;
      if (text.isNotEmpty) sendMessage(text);
      return;
    }

    await startListening();
  }

  Future<void> startListening() async {
    if (!speechAvailable) {
      speechAvailable = await speech.initialize(
        onStatus: _onSpeechStatus,
        onError: (e) => setState(() => isListening = false),
      );
    }

    if (!speechAvailable) {
      _showSnack("Speech recognition isn't available. Check microphone permission in Settings.");
      return;
    }

    final localeId = localeMap[selectedLanguage] ?? "en_US";

    setState(() {
      isListening = true;
      voiceModeActive = true;
      liveTranscript = "";
      controller.clear();
    });

    await speech.listen(
      localeId: localeId,
      onResult: (SpeechRecognitionResult result) {
        setState(() {
          liveTranscript = result.recognizedWords;
          controller.text = result.recognizedWords;
        });
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          speech.stop();
          setState(() => isListening = false);
          final text = result.recognizedWords.trim();
          voiceModeActive = false;
          sendMessage(text);
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: true,
      listenMode: ListenMode.confirmation,
    );
  }

  /// Strips markdown/list formatting the model uses for on-screen bullets
  /// so text-to-speech doesn't read out "asterisk" or "hash" symbols.
  String _sanitizeForSpeech(String text) {
    return text
        .replaceAll(RegExp(r'[*_#`]'), '')
        .replaceAll(RegExp(r'^[\s]*[-•]\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\n{2,}'), '. ')
        .replaceAll('\n', '. ')
        .trim();
  }

  Future<void> speak(String text) async {
    final localeId = localeMap[selectedLanguage] ?? "en_US";
    final ttsLocale = localeId.replaceAll('_', '-'); // flutter_tts wants "kn-IN"

    bool available = true;
    try {
      final isAvailable = await tts.isLanguageAvailable(ttsLocale);
      available = isAvailable == true || isAvailable == 1;
    } catch (_) {
      // Some platforms don't support the availability check; assume yes
      // and let setLanguage fail silently below if it truly isn't there.
    }

    if (!available) {
      _showSnack("No $selectedLanguage voice installed on this device — showing text reply only.");
      return;
    }

    await tts.stop();
    await tts.setLanguage(ttsLocale);
    await tts.setSpeechRate(0.45);

    setState(() => isSpeaking = true);
    await tts.speak(_sanitizeForSpeech(text));
  }

  Widget buildBubble(ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!msg.isUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primaryContainer,
              child: const Icon(Icons.smart_toy, color: AppColors.onPrimary, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: msg.isUser ? AppColors.primary : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
                  bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                ),
                border: msg.isUser ? null : Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: Text(
                msg.message,
                style: AppTextStyles.bodyLg(color: msg.isUser ? AppColors.onPrimary : AppColors.onSurface),
              ),
            ),
          ),
          if (msg.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.surfaceVariant,
              child: const Icon(Icons.person, color: AppColors.onSurfaceVariant, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryContainer,
              child: const Icon(Icons.smart_toy, color: AppColors.onPrimary, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KISANAI Assistant', style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                Text(
                  isSpeaking ? 'Speaking…' : (isListening ? 'Listening…' : 'Online'),
                  style: AppTextStyles.labelMd(color: AppColors.secondary),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedLanguage,
                icon: const Icon(Icons.expand_more, size: 18),
                borderRadius: BorderRadius.circular(12),
                items: languages
                    .map((e) => DropdownMenuItem(value: e, child: Text(e, style: AppTextStyles.labelMd())))
                    .toList(),
                onChanged: (value) async {
                  if (value == null) return;
                  // Switching language mid-conversation shouldn't leave a
                  // stale voice session running in the old language.
                  if (isListening) {
                    await speech.stop();
                  }
                  if (isSpeaking) {
                    await tts.stop();
                  }
                  setState(() {
                    selectedLanguage = value;
                    isListening = false;
                    isSpeaking = false;
                  });
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? _EmptyState(onSuggestionTap: (q) => sendMessage(q), suggestions: suggestedQuestions)
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: loading ? messages.length + 1 : messages.length,
                    itemBuilder: (context, index) {
                      if (loading && index == messages.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.primaryContainer,
                                child: const Icon(Icons.smart_toy, color: AppColors.onPrimary, size: 16),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                                ),
                                child: Text('KISANAI is typing…', style: AppTextStyles.bodyMd()),
                              ),
                            ],
                          ),
                        );
                      }
                      return buildBubble(messages[index]);
                    },
                  ),
          ),
          if (isListening)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  liveTranscript.isEmpty ? "Listening in $selectedLanguage…" : liveTranscript,
                  style: AppTextStyles.bodyMd(color: AppColors.onSurfaceVariant),
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: loading ? null : (_) => sendMessage(),
                      enabled: !isListening && !loading,
                      decoration: InputDecoration(
                        hintText: "Ask a farming question…",
                        filled: true,
                        fillColor: AppColors.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedBuilder(
                    animation: pulseController,
                    builder: (context, child) {
                      final scale = isListening ? 1.0 + (pulseController.value * 0.15) : 1.0;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isListening
                            ? AppColors.errorContainer
                            : (isSpeaking ? AppColors.primaryContainer : AppColors.surfaceContainerLow),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          isSpeaking ? Icons.stop_circle : (isListening ? Icons.mic : Icons.mic_none),
                          color: isListening
                              ? AppColors.onErrorContainer
                              : (isSpeaking ? AppColors.onPrimary : AppColors.onSurfaceVariant),
                        ),
                        tooltip: isSpeaking
                            ? "Stop speaking"
                            : (isListening ? "Stop listening" : "Speak your question"),
                        onPressed: onMicTap,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: IconButton(
                      icon: loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                            )
                          : const Icon(Icons.send, color: AppColors.onPrimary),
                      onPressed: (isListening || loading) ? null : () => sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final List<String> suggestions;
  final ValueChanged<String> onSuggestionTap;
  const _EmptyState({required this.suggestions, required this.onSuggestionTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy_outlined, color: AppColors.onPrimary, size: 34),
            ),
            const SizedBox(height: 16),
            Text('Ask KISANAI anything', style: AppTextStyles.titleLg()),
            const SizedBox(height: 6),
            Text('Crop care, disease control, market advice — in your language.',
                style: AppTextStyles.bodyMd(), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suggestions
                  .map((q) => ActionChip(
                        label: Text(q, style: AppTextStyles.labelMd()),
                        backgroundColor: AppColors.surfaceContainerLow,
                        onPressed: () => onSuggestionTap(q),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
