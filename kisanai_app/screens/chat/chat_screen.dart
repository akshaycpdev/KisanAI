import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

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

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();

  bool loading = false;
  bool isListening = false;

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

  final Map<String, String> localeMap = {
    "English": "en-US",
    "Kannada": "kn-IN",
    "Hindi": "hi-IN",
    "Tamil": "ta-IN",
    "Telugu": "te-IN",
    "Malayalam": "ml-IN",
  };

  final List<String> suggestedQuestions = const [
    "What's causing yellow leaves?",
    "Best fertilizer for tomatoes",
    "How to control pests naturally?",
  ];

  @override
  void initState() {
    super.initState();
    initSpeech();
  }

  Future<void> initSpeech() async {
    await speech.initialize();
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
    final content = (text ?? controller.text).trim();
    if (content.isEmpty) return;

    setState(() {
      messages.add(ChatMessage(message: content, isUser: true));
      loading = true;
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

      setState(() {
        messages.add(ChatMessage(message: reply, isUser: false));
      });

      scrollBottom();
      await speak(reply);
    } catch (e) {
      setState(() {
        messages.add(ChatMessage(message: "Error : $e", isUser: false));
      });
    }

    setState(() => loading = false);
    scrollBottom();
  }

  Future<void> startListening() async {
    if (!isListening) {
      bool available = await speech.initialize();
      if (available) {
        setState(() => isListening = true);
        speech.listen(
          localeId: localeMap[selectedLanguage],
          onResult: (result) {
            setState(() => controller.text = result.recognizedWords);
          },
        );
      }
    } else {
      setState(() => isListening = false);
      speech.stop();
    }
  }

  Future<void> speak(String text) async {
    await tts.setLanguage(localeMap[selectedLanguage]!);
    await tts.setSpeechRate(0.45);
    await tts.speak(text);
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
                Text('Online', style: AppTextStyles.labelMd(color: AppColors.secondary)),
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
                onChanged: (value) => setState(() => selectedLanguage = value!),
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
                      onSubmitted: (_) => sendMessage(),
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
                  Container(
                    decoration: BoxDecoration(
                      color: isListening ? AppColors.errorContainer : AppColors.surfaceContainerLow,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(isListening ? Icons.mic : Icons.mic_none,
                          color: isListening ? AppColors.onErrorContainer : AppColors.onSurfaceVariant),
                      onPressed: startListening,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: AppColors.onPrimary),
                      onPressed: () => sendMessage(),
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
