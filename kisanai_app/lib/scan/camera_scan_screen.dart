import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Live scanning camera for leaf capture: a real-time preview with a
/// framing guide, similar to a QR-code scanner, instead of "open native
/// camera app, take a photo, confirm" (which made it easy to accidentally
/// photograph a hand/background and have it confidently misclassified).
///
/// The user aligns the leaf inside the on-screen frame; on capture, the
/// photo is cropped down to that frame before being returned, so what's
/// sent for analysis matches what was actually framed.
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _controller;
  Future<void>? _initFuture;
  List<CameraDescription> _cameras = [];
  bool _capturing = false;
  bool _flashOn = false;
  String? _error;

  late final AnimationController _scanAnim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initFuture = _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _error = 'No camera found on this device.');
        return;
      }
      final back = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = controller;
      await controller.initialize();
      if (!mounted) return;
      setState(() {});
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = (e.code == 'CameraAccessDenied' || e.code == 'CameraAccessDeniedWithoutPrompt')
            ? 'Please allow camera permission in Settings to scan leaves.'
            : 'Could not start camera: ${e.description ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not start camera: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      setState(() => _initFuture = _initCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanAnim.dispose();
    _controller?.dispose();
    super.dispose();
  }

  /// Centered square frame — close to a single-leaf crop — covering ~78%
  /// of the screen width, positioned a bit above center so it clears the
  /// bottom capture-button bar and top instructions text.
  Rect _frameRect(Size size) {
    final w = size.width * 0.78;
    final left = (size.width - w) / 2;
    final top = size.height * 0.26;
    return Rect.fromLTWH(left, top, w, w);
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      _flashOn = !_flashOn;
      await controller.setFlashMode(_flashOn ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() {});
    } catch (_) {
      _flashOn = !_flashOn; // revert if the device rejected it
    }
  }

  Future<void> _pickFromGallery() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    Navigator.pop(context, File(picked.path));
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final shot = await controller.takePicture();
      final cropped = await _cropToFrame(shot.path);
      if (!mounted) return;
      Navigator.pop(context, cropped);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Capture failed: $e')));
      setState(() => _capturing = false);
    }
  }

  /// Crops the full-resolution photo down to roughly the on-screen scan
  /// frame. The preview is rendered with BoxFit.cover, so this first works
  /// out what part of the source image is actually visible on screen, then
  /// maps the frame's fractional position/size onto that visible region.
  Future<File> _cropToFrame(String path) async {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return File(path);

    final previewW = decoded.width.toDouble();
    final previewH = decoded.height.toDouble();

    final screenSize = MediaQuery.of(context).size;
    final frame = _frameRect(screenSize);
    final fracLeft = frame.left / screenSize.width;
    final fracTop = frame.top / screenSize.height;
    final fracW = frame.width / screenSize.width;
    final fracH = frame.height / screenSize.height;

    final screenAspect = screenSize.width / screenSize.height;
    final imageAspect = previewW / previewH;

    double visW, visH, visX, visY;
    if (imageAspect > screenAspect) {
      // Source is relatively wider than the screen -> sides get cropped by cover.
      visH = previewH;
      visW = previewH * screenAspect;
      visX = (previewW - visW) / 2;
      visY = 0;
    } else {
      visW = previewW;
      visH = previewW / screenAspect;
      visX = 0;
      visY = (previewH - visH) / 2;
    }

    final cropX = (visX + fracLeft * visW).clamp(0, previewW - 1).toDouble();
    final cropY = (visY + fracTop * visH).clamp(0, previewH - 1).toDouble();
    final cropW = (fracW * visW).clamp(1, previewW - cropX).toDouble();
    final cropH = (fracH * visH).clamp(1, previewH - cropY).toDouble();

    final cropped = img.copyCrop(
      decoded,
      x: cropX.round(),
      y: cropY.round(),
      width: cropW.round(),
      height: cropH.round(),
    );

    // Resize cropped leaf to 600px max so it uploads in 0.1s instead of 15s
    final optimized = (cropped.width > 600 || cropped.height > 600)
        ? img.copyResize(cropped, width: 600, height: 600)
        : cropped;

    final dir = await getTemporaryDirectory();
    final outPath = '${dir.path}/scan_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final outFile = File(outPath)..writeAsBytesSync(img.encodeJpg(optimized, quality: 80));
    return outFile;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (_error != null) {
            return _ErrorView(
              message: _error!,
              onRetry: () => setState(() {
                _error = null;
                _initFuture = _initCamera();
              }),
            );
          }
          final controller = _controller;
          if (controller == null || !controller.value.isInitialized) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }
          final size = MediaQuery.of(context).size;
          final frame = _frameRect(size);
          return Stack(
            fit: StackFit.expand,
            children: [
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.previewSize?.height ?? size.width,
                    height: controller.value.previewSize?.width ?? size.height,
                    child: CameraPreview(controller),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _scanAnim,
                builder: (context, _) => CustomPaint(
                  size: size,
                  painter: _ScanOverlayPainter(frame: frame, progress: _scanAnim.value),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white, size: 28),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: _toggleFlash,
                          icon: Icon(
                            _flashOn ? Icons.flash_on : Icons.flash_off,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: frame.top - 48,
                child: Text(
                  'Align a single leaf inside the frame',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyLg(color: Colors.white).copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 40,
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _RoundIconButton(icon: Icons.image_outlined, onTap: _pickFromGallery),
                      const SizedBox(width: 32),
                      GestureDetector(
                        onTap: _capture,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Container(
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                            child: _capturing
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 32),
                      const SizedBox(width: 48), // balances the gallery button so the shutter stays centered
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.18)),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 48),
            const SizedBox(height: 16),
            Text(message, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dims everything outside [frame] and draws a rounded scan-frame with
/// corner brackets plus a moving line — the "point the camera at the
/// subject" pattern from QR scanners, rather than a plain shutter button
/// over a full, unguided preview.
class _ScanOverlayPainter extends CustomPainter {
  final Rect frame;
  final double progress;
  _ScanOverlayPainter({required this.frame, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(frame, const Radius.circular(24));

    final maskPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(maskPath, Paint()..color = Colors.black.withValues(alpha: 0.55));

    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, borderPaint);

    final bracketPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const len = 26.0;
    void corner(Offset a, Offset b, Offset c) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy);
      canvas.drawPath(path, bracketPaint);
    }

    corner(frame.topLeft + const Offset(0, len), frame.topLeft, frame.topLeft + const Offset(len, 0));
    corner(frame.topRight + const Offset(-len, 0), frame.topRight, frame.topRight + const Offset(0, len));
    corner(frame.bottomLeft + const Offset(0, -len), frame.bottomLeft, frame.bottomLeft + const Offset(len, 0));
    corner(frame.bottomRight + const Offset(-len, 0), frame.bottomRight, frame.bottomRight + const Offset(0, -len));

    final lineY = frame.top + frame.height * progress;
    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.primary.withValues(alpha: 0.0),
          AppColors.primary.withValues(alpha: 0.9),
          AppColors.primary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(frame.left, lineY - 1, frame.width, 2))
      ..strokeWidth = 2;
    canvas.drawLine(Offset(frame.left + 6, lineY), Offset(frame.right - 6, lineY), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ScanOverlayPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.frame != frame;
}
