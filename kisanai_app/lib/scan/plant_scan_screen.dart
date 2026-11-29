import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../models/crop_recommendation_model.dart';
import '../models/disease_risk_model.dart';
import '../models/history_model.dart';
import '../models/weather_model.dart';
import '../services/advisory_service.dart';
import '../services/api_service.dart';
import '../services/crop_recommendation_service.dart';
import '../services/disease_risk_service.dart';
import '../services/history_service.dart';
import '../services/location_service.dart';
import '../services/severity_service.dart';
import '../services/tts_service.dart';
import '../services/weather_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_top_bar.dart';
import '../screens/result/result_screen.dart';
import 'camera_scan_screen.dart';

/// Matches Stitch plant_scan: dashed upload area, camera/gallery buttons,
/// primary "Analyze Plant" action, and a best-results tips card.
class PlantScanScreen extends StatefulWidget {
  const PlantScanScreen({super.key});

  @override
  State<PlantScanScreen> createState() => _PlantScanScreenState();
}

class _PlantScanScreenState extends State<PlantScanScreen> {
  File? _selectedImage;
  bool _analyzing = false;
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (picked == null) return;
      if (!mounted) return;
      setState(() => _selectedImage = File(picked.path));
    } on PlatformException catch (e) {
      if (!mounted) return;
      final message = e.code == 'camera_access_denied' || e.code == 'photo_access_denied'
          ? 'Please allow camera/photo permission in Settings to continue.'
          : 'Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}: ${e.message ?? e.code}';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
    }
  }

  /// Opens the live scan camera (framing guide, like a QR scanner) instead
  /// of the plain native camera intent. Aligning the leaf inside the frame
  /// before capture cuts down on accidental shots of hands/background
  /// getting sent to the model and confidently misclassified.
  Future<void> _openScanCamera() async {
    final result = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const CameraScanScreen(), fullscreenDialog: true),
    );
    if (result == null || !mounted) return;
    setState(() => _selectedImage = result);
  }

  Future<void> _analyze() async {
    if (_selectedImage == null) return;
    setState(() => _analyzing = true);

    try {
      // 1. Kick off prediction and location simultaneously in parallel
      final predictFuture = ApiService.predict(_selectedImage!.path);
      final locationFuture = LocationService.getLocation(timeout: const Duration(seconds: 4));

      // Wait for AI prediction
      final response = await predictFuture;
      final confidence = (response['confidence'] as num?)?.toDouble() ?? 0.0;

      // 2. Fetch location/weather safely without blocking
      WeatherModel? weather;
      List<CropRecommendationModel> recommendedCrops = [];
      DiseaseRiskModel? diseaseRisk;

      try {
        final location = await locationFuture.timeout(const Duration(seconds: 2), onTimeout: () => null);
        if (location != null) {
          weather = await WeatherService.getWeather(location.latitude, location.longitude)
              .timeout(const Duration(seconds: 3), onTimeout: () => null);
          if (weather != null) {
            recommendedCrops = CropRecommendationService.recommend(weather.temperature, weather.humidity);
            diseaseRisk = DiseaseRiskService.calculate(
              temperature: weather.temperature,
              humidity: weather.humidity,
            );
          }
        }
      } catch (_) {}

      final advisory = AdvisoryService.getAdvice(response['disease'] ?? 'Unknown');
      final severity = SeverityService.getSeverity(confidence);

      // 3. Save prediction in background (non-blocking)
      try {
        HistoryService.savePrediction(
          HistoryModel(
            crop: response['crop'] ?? 'Unknown',
            disease: response['disease'] ?? 'Unknown',
            confidence: confidence,
            imagePath: _selectedImage!.path,
            date: DateTime.now().toString(),
          ),
        );
      } catch (_) {}

      // 4. Start voice readout non-blocking (safely guarded)
      try {
        TTSService.speak(
          crop: response['crop'] ?? 'Crop',
          disease: response['disease'] ?? 'Disease',
          confidence: confidence,
        );
      } catch (_) {}

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            image: _selectedImage!,
            result: response,
            weather: weather,
            advisory: advisory,
            severity: severity,
            diseaseRisk: diseaseRisk,
            recommendedCrops: recommendedCrops,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _analyze,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Text('Plant Scan Analysis', style: AppTextStyles.titleLg(), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  'Upload or take a photo of a leaf or crop to detect diseases, pests, or nutrient deficiencies.',
                  style: AppTextStyles.bodyMd(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                GestureDetector(
                  onTap: () => _pickImage(ImageSource.gallery),
                  child: Container(
                    height: 280,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.outlineVariant, width: 2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _selectedImage == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 32),
                              ),
                              const SizedBox(height: 16),
                              Text('Tap to select image', style: AppTextStyles.bodyLg().copyWith(fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              Text('Supports JPG, PNG (Max 10MB)', style: AppTextStyles.bodyMd()),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(_selectedImage!, fit: BoxFit.cover),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: GestureDetector(
                                  onTap: () => setState(() => _selectedImage = null),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainerHighest.withValues(alpha: 0.85),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, size: 20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: OutlinedButton.icon(
                          onPressed: _openScanCamera,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surfaceContainerHighest,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.photo_camera_outlined, color: AppColors.onSurface),
                          label: Text('Camera', style: AppTextStyles.labelLg()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surfaceContainerHighest,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.image_outlined, color: AppColors.onSurface),
                          label: Text('Gallery', style: AppTextStyles.labelLg()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: (_selectedImage == null || _analyzing) ? null : _analyze,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimary,
                      disabledBackgroundColor: AppColors.primaryContainer.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    icon: _analyzing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.troubleshoot_outlined),
                    label: Text(_analyzing ? 'Analyzing…' : 'Analyze Plant',
                        style: AppTextStyles.labelLg(color: AppColors.onPrimary).copyWith(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline, size: 16, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('Analysis processed securely on-device', style: AppTextStyles.labelMd()),
                  ],
                ),
                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lightbulb_outline, color: AppColors.secondary),
                          const SizedBox(width: 8),
                          Text('Best Results', style: AppTextStyles.labelLg()),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _TipRow('Ensure good lighting, avoid heavy shadows.'),
                      const SizedBox(height: 6),
                      _TipRow('Focus on a single affected leaf or area.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final String text;
  const _TipRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_circle, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppTextStyles.bodyMd())),
      ],
    );
  }
}
