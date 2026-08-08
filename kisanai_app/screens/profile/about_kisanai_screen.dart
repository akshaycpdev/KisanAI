import 'package:flutter/material.dart';

import '../../l10n/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class AboutKisanaiScreen extends StatelessWidget {
  const AboutKisanaiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                  ),
                  Text(context.tr('profile_about'), style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(Icons.eco, color: AppColors.onPrimary, size: 42),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text('KISANAI', style: AppTextStyles.headlineLg().copyWith(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text('Version 1.0.0', style: AppTextStyles.bodyMd()),
                    ),
                    const SizedBox(height: 24),

                    _Section(
                      title: 'Our Mission',
                      body:
                          'KISANAI puts an agronomist in every farmer\'s pocket. We combine AI-powered crop '
                          'diagnostics, satellite field monitoring, live market prices, and weather intelligence '
                          'into one simple app, so farmers can make faster, better decisions and grow healthier, '
                          'more profitable harvests.',
                    ),
                    _Section(
                      title: 'What KISANAI Does',
                      bullets: const [
                        'Scan crop leaves to instantly detect diseases and pests',
                        'Get fertilizer and treatment recommendations tailored to your crop and soil',
                        'Track field health with satellite imagery and NDVI monitoring',
                        'Check live mandi (market) prices before you sell',
                        'Chat with an AI assistant for on-the-spot farming advice',
                        'Discover nearby agri-input shops and government schemes',
                      ],
                    ),
                    _Section(
                      title: 'Why We Built This',
                      body:
                          'Millions of farmers lose part of their harvest every year to diseases caught too late, '
                          'unpredictable weather, and limited access to expert advice. KISANAI was built to close '
                          'that gap using technology that is fast, affordable, and works in the field, not just in '
                          'a lab.',
                    ),
                    _Section(
                      title: 'Contact Us',
                      body: 'We would love to hear from you.',
                      bullets: const [
                        'Email: support@kisanai.app',
                        'Website: www.kisanai.app',
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text('Made with care for farmers everywhere 🌾', style: AppTextStyles.bodyMd()),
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

class _Section extends StatelessWidget {
  final String title;
  final String? body;
  final List<String>? bullets;

  const _Section({required this.title, this.body, this.bullets});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleLg().copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (body != null) Text(body!, style: AppTextStyles.bodyMd().copyWith(color: AppColors.onSurface, height: 1.5)),
          if (bullets != null) ...[
            if (body != null) const SizedBox(height: 10),
            ...bullets!.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(b, style: AppTextStyles.bodyMd().copyWith(color: AppColors.onSurface, height: 1.5))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
