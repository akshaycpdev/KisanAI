import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../models/chat_message.dart';
import '../../services/chat_service.dart';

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

  Future<void> sendMessage() async {
    if (controller.text.trim().isEmpty) return;

    String text = controller.text.trim();

    setState(() {
      messages.add(
        ChatMessage(
          message: text,
          isUser: true,
        ),
      );

      loading = true;
    });

    controller.clear();
    scrollBottom();

    try {
      String reply = await ChatService.sendMessage(
        message: text,
        language: selectedLanguage,
        crop: widget.crop,
        disease: widget.disease,
        confidence: widget.confidence,
      );

      setState(() {
        messages.add(
          ChatMessage(
            message: reply,
            isUser: false,
          ),
        );
      });

      scrollBottom();

      await speak(reply);
    } catch (e) {
      setState(() {
        messages.add(
          ChatMessage(
            message: "Error : $e",
            isUser: false,
          ),
        );
      });
    }

    setState(() {
      loading = false;
    });

    scrollBottom();
  }

  Future<void> startListening() async {
    if (!isListening) {
      bool available = await speech.initialize();

      if (available) {
        setState(() {
          isListening = true;
        });

        speech.listen(
          localeId: localeMap[selectedLanguage],
          onResult: (result) {
            setState(() {
              controller.text = result.recognizedWords;
            });
          },
        );
      }
    } else {
      setState(() {
        isListening = false;
      });

      speech.stop();
    }
  }

  Future<void> speak(String text) async {
    await tts.setLanguage(
      localeMap[selectedLanguage]!,
    );

    await tts.setSpeechRate(0.45);

    await tts.speak(text);
  }

  Widget buildBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: msg.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!msg.isUser)
            const CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(
                Icons.smart_toy,
                color: Colors.white,
              ),
            ),

          const SizedBox(width: 8),

          Flexible(
            child: Container(
              margin: const EdgeInsets.symmetric(
                vertical: 5,
              ),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: msg.isUser
                    ? Colors.green
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                msg.message,
                style: TextStyle(
                  color: msg.isUser
                      ? Colors.white
                      : Colors.black,
                  fontSize: 16,
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          if (msg.isUser)
            const CircleAvatar(
              backgroundColor: Colors.blue,
              child: Icon(
                Icons.person,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AgriAI Assistant"),
        centerTitle: true,
      ),
      body: Column(
        children: [

          Padding(
            padding: const EdgeInsets.all(10),
            child: DropdownButtonFormField<String>(
              value: selectedLanguage,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Language",
              ),
              items: languages
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(e),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedLanguage = value!;
                });
              },
            ),
          ),

          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(10),
              itemCount:
                  loading ? messages.length + 1 : messages.length,
              itemBuilder: (context, index) {
                if (loading && index == messages.length) {
                  return const Padding(
                    padding: EdgeInsets.all(10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.green,
                          child: Icon(
                            Icons.smart_toy,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text("AgriAI is typing..."),
                      ],
                    ),
                  );
                }

                return buildBubble(messages[index]);
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [

                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => sendMessage(),
                    decoration: InputDecoration(
                      hintText: "Ask farming question...",
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),

                IconButton(
                  icon: Icon(
                    isListening
                        ? Icons.mic
                        : Icons.mic_none,
                  ),
                  color: Colors.red,
                  onPressed: startListening,
                ),

                IconButton(
                  icon: const Icon(Icons.send),
                  color: Colors.green,
                  onPressed: sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}