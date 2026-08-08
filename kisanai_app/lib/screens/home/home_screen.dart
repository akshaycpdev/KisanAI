import 'dart:io';
import '../chat/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/advisory_model.dart';
import '../../models/history_model.dart';
import '../../models/severity_model.dart';
import '../../models/weather_model.dart';
import '../../screens/history/history_screen.dart';
import '../../services/advisory_service.dart';
import '../../services/api_service.dart';
import '../../services/history_service.dart';
import '../../services/location_service.dart';
import '../shops/nearby_shops_map_screen.dart';
import '../../services/pdf_service.dart';
import '../../services/severity_service.dart';
import '../../services/tts_service.dart';
import '../../services/weather_service.dart';
import '../profile/profile_screen.dart';
import '../../models/crop_recommendation_model.dart';
import '../../services/crop_recommendation_service.dart';
import '../../models/disease_risk_model.dart';
import '../../services/disease_risk_service.dart';
import '../../scan/camera_scan_screen.dart';

// Note: Ensure ChatScreen import path matches your project structure:
// import '../chat/chat_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? image;
  Map<String, dynamic>? result;
  WeatherModel? weather;
  bool loading = false;
  AdvisoryModel? advisory;
  SeverityModel? severity;
  DiseaseRiskModel? diseaseRisk;
  List<CropRecommendationModel> recommendedCrops = [];

  Future<void> pickImage(ImageSource source) async {
    final picker = ImagePicker();

    final picked = await picker.pickImage(
      source: source,
      imageQuality: 90,
    );

    if (picked == null) return;
    await _analyzeFile(File(picked.path));
  }

  /// Opens the live scan camera (framing guide, like a QR scanner) instead
  /// of the plain native camera intent, so the leaf gets aligned in-frame
  /// before capture rather than accidentally photographing a hand/background
  /// and having it confidently misclassified.
  Future<void> _openScanCamera() async {
    final captured = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const CameraScanScreen(), fullscreenDialog: true),
    );
    if (captured == null) return;
    await _analyzeFile(captured);
  }

  Future<void> _analyzeFile(File file) async {
    setState(() {
      image = file;
      result = null;
      weather = null;
      advisory = null;
      severity = null;
      recommendedCrops = [];
      diseaseRisk = null;
      loading = true;
    });

    try {
      final response = await ApiService.predict(file.path);

      final location = await LocationService.getLocation();

      if (location != null) {
        weather = await WeatherService.getWeather(
          location.latitude,
          location.longitude,
        );
      }

      if (weather != null) {
        recommendedCrops = CropRecommendationService.recommend(
          weather!.temperature,
          weather!.humidity,
        );

        // FIX: Ensured weather is not null before calculating disease risk
        diseaseRisk = DiseaseRiskService.calculate(
          temperature: weather!.temperature,
          humidity: weather!.humidity,
        );
      }

      await HistoryService.savePrediction(
        HistoryModel(
          crop: response["crop"] ?? "Unknown",
          disease: response["disease"] ?? "Unknown",
          confidence: (response["confidence"] as num).toDouble(),
          imagePath: file.path,
          date: DateTime.now().toString(),
        ),
      );

      setState(() {
        result = response;
        advisory = AdvisoryService.getAdvice(
          response["disease"] ?? "Unknown",
        );
        severity = SeverityService.getSeverity(
          (response["confidence"] as num).toDouble(),
        );
      });

      await TTSService.speak(
        crop: response["crop"],
        disease: response["disease"],
        confidence: (response["confidence"] as num).toDouble(),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    }

    setState(() {
      loading = false;
    });
  }

  Color confidenceColor(double confidence) {
    if (confidence >= 90) {
      return Colors.green;
    }

    if (confidence >= 70) {
      return Colors.orange;
    }

    return Colors.red;
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget bulletList(List<dynamic> items) {
    if (items.isEmpty) {
      return const Text("Not available");
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text("• $e"),
            ),
          )
          .toList(),
    );
  }

  // FIX: Converted the floating chatbot button into a helper method
 Widget buildChatbotButton() {
  return ElevatedButton.icon(
    icon: const Icon(Icons.smart_toy),
    label: const Text("AI Chatbot"),
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            crop: result?["crop"],
            disease: result?["disease"],
            confidence: result == null
                ? null
                : (result!["confidence"] as num).toDouble(),
          ),
        ),
      );
    },
  );
}
  @override
  Widget build(BuildContext context) {
    final confidence = result == null
        ? 0.0
        : (result!["confidence"] as num).toDouble();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        centerTitle: true,
        title: const Text("KISANAI"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: "Profile",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProfileScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: "History",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
  children: [

    Expanded(
      child: SizedBox(
        height: 60,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: _openScanCamera,
          icon: const Icon(Icons.camera_alt),
          label: const Text(
            "Camera",
            style: TextStyle(fontSize: 17),
          ),
        ),
      ),
    ),

    const SizedBox(width: 15),

    Expanded(
      child: SizedBox(
        height: 60,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: () => pickImage(ImageSource.gallery),
          icon: const Icon(Icons.photo_library),
          label: const Text(
            "Gallery",
            style: TextStyle(fontSize: 17),
          ),
        ),
      ),
    ),

  ],
),
            const SizedBox(height: 10),
            // Added AI Chatbot button under action row
            buildChatbotButton(),
            const SizedBox(height: 20),
            if (result != null)
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "🌱 Crop: ${result!["crop"]}",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "🦠 Disease: ${result!["disease"]}",
                        style: const TextStyle(
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "📈 Confidence",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: confidence / 100,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(10),
                        color: confidenceColor(confidence),
                        backgroundColor: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          "${confidence.toStringAsFixed(2)}%",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        "⚡ Inference: ${result!["inference_ms"]} ms",
                        style: const TextStyle(
                          fontSize: 17,
                        ),
                      ),
                      const Divider(height: 30),
                      if (weather != null) ...[
                        const Text(
                          "🌦 Current Weather",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "🌡 Temperature: ${weather!.temperature.toStringAsFixed(1)} °C",
                          style: const TextStyle(fontSize: 17),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "💧 Humidity: ${weather!.humidity}%",
                          style: const TextStyle(fontSize: 17),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "☁ Condition: ${weather!.condition}",
                          style: const TextStyle(fontSize: 17),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "📝 ${weather!.description}",
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Divider(height: 30),
                      ],
                      sectionTitle("📝 Description"),
                      Text(
                        result!["description"] ?? "No description available.",
                      ),
                      sectionTitle("🤒 Symptoms"),
                      bulletList(
                        result!["symptoms"] ?? [],
                      ),
                      sectionTitle("💊 Treatment"),
                      bulletList(
                        result!["treatment"] ?? [],
                      ),
                      sectionTitle("🛡 Prevention"),
                      bulletList(
                        result!["prevention"] ?? [],
                      ),

                      if (recommendedCrops.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Card(
                          color: Colors.lightGreen.shade50,
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "🌾 Recommended Crops",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                                const SizedBox(height: 15),
                                ...recommendedCrops.map(
                                  (crop) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          crop.crop,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          crop.reason,
                                          style: const TextStyle(fontSize: 15),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 30),
                      ],

                      if (diseaseRisk != null) ...[
                        const SizedBox(height: 20),
                        Card(
                          color: Colors.red.shade50,
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "🦠 Disease Risk Prediction",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  diseaseRisk!.level,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: diseaseRisk!.level.contains("HIGH")
                                        ? Colors.red
                                        : diseaseRisk!.level.contains("MEDIUM")
                                            ? Colors.orange
                                            : Colors.green,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  diseaseRisk!.message,
                                  style: const TextStyle(
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 30),
                      ],

                      if (severity != null) ...[
                        const SizedBox(height: 25),
                        Card(
                          color: Colors.orange.shade50,
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "🚨 Disease Severity",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
  severity!.severity,
  style: const TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: Colors.red,
  ),
),
                                const SizedBox(height: 10),
                                Text(
                                  severity!.recommendation,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (advisory != null) ...[
                        const SizedBox(height: 25),
                        Card(
                          color: Colors.lightGreen.shade50,
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "🌾 Smart Advisory",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  advisory!.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  advisory!.message,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(height: 15),
                                Text(
                                  "Recommendation",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  advisory!.recommendation,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(
                            Icons.picture_as_pdf,
                          ),
                          label: const Text(
                            "Generate PDF Report",
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                          ),
                          onPressed: () async {
                            await PdfService.generateReport(
                              crop: result!["crop"],
                              disease: result!["disease"],
                              confidence: confidence,
                              inference: (result!["inference_ms"] as num).toDouble(),
                              description: result!["description"] ?? "",
                              symptoms: result!["symptoms"] ?? [],
                              treatment: result!["treatment"] ?? [],
                              prevention: result!["prevention"] ?? [],
                              image: image!,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.store),
                          label: const Text("Nearby Agriculture Shops"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const NearbyShopsMapScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              image = null;
                              result = null;
                              weather = null;
                              advisory = null;
                              severity = null;
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text(
                            "Scan Another Plant",
                            style: TextStyle(fontSize: 16),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}