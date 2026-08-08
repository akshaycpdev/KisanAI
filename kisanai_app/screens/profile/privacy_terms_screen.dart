import 'package:flutter/material.dart';

import '../../l10n/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class PrivacyTermsScreen extends StatefulWidget {
  const PrivacyTermsScreen({super.key});

  @override
  State<PrivacyTermsScreen> createState() => _PrivacyTermsScreenState();
}

class _PrivacyTermsScreenState extends State<PrivacyTermsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
                  Text(context.tr('profile_privacy_terms'), style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.onSurfaceVariant,
              indicatorColor: AppColors.primary,
              labelStyle: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600),
              tabs: [
                Tab(text: context.tr('privacy_tab')),
                Tab(text: context.tr('terms_tab')),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  _LegalDoc(text: _privacyPolicy),
                  _LegalDoc(text: _termsOfService),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalDoc extends StatelessWidget {
  final String text;
  const _LegalDoc({required this.text});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('privacy_last_updated'), style: AppTextStyles.bodyMd()),
          const SizedBox(height: 16),
          Text(text, style: AppTextStyles.bodyMd().copyWith(color: AppColors.onSurface, height: 1.6)),
        ],
      ),
    );
  }
}

const String _privacyPolicy = '''
1. Introduction

KISANAI ("we", "us", or "our") provides an app that helps farmers diagnose crop diseases, monitor fields, and access market and weather information. This Privacy Policy explains what information we collect, how we use it, and the choices you have.

2. Information We Collect

• Profile information you provide, such as your name, phone number, location, farm size, and primary crop.
• Crop images you upload for disease scanning and diagnosis history.
• Location data, used to show local weather, nearby shops, and satellite field data, when you grant permission.
• Usage data, such as app interactions and device information, to help us improve KISANAI.

3. How We Use Your Information

• To provide crop diagnosis, fertilizer recommendations, weather, and market price features.
• To personalize your experience, including your selected app language.
• To send notifications about disease risk, weather alerts, and scheme updates, if you have notifications turned on.
• To maintain, secure, and improve the app.

4. How We Share Information

We do not sell your personal information. We may share data with service providers who help us operate KISANAI (such as cloud hosting and satellite imagery providers), and when required by law.

5. Data Storage and Security

Your profile and preferences are stored securely, and reasonable technical safeguards are used to protect your data from unauthorized access, loss, or misuse.

6. Your Choices

You can update your profile information at any time from the Profile screen, turn notifications on or off in App Settings, and request deletion of your account and associated data by contacting us.

7. Children's Privacy

KISANAI is intended for use by adults working in agriculture and is not directed at children under 13.

8. Changes to This Policy

We may update this Privacy Policy from time to time. We will notify you of significant changes within the app.

9. Contact Us

If you have questions about this Privacy Policy, contact us at support@kisanai.app.
''';

const String _termsOfService = '''
1. Acceptance of Terms

By downloading, accessing, or using KISANAI, you agree to be bound by these Terms of Service. If you do not agree, please do not use the app.

2. Use of the App

KISANAI is provided to help farmers with crop diagnosis, field monitoring, market prices, weather information, and related agricultural guidance. You agree to use the app only for lawful purposes and in accordance with these Terms.

3. Not a Substitute for Professional Advice

Crop disease diagnoses, fertilizer recommendations, and other guidance provided by KISANAI are generated with the help of AI and are intended to support, not replace, your own judgment and advice from qualified agronomists, extension officers, or agricultural experts. We do not guarantee the accuracy, completeness, or outcome of any recommendation.

4. Your Account and Content

You are responsible for the accuracy of the information you provide, including your profile details and uploaded images. You retain ownership of the content you upload, and you grant KISANAI a limited license to use it solely to provide the app's features to you.

5. Acceptable Use

You agree not to misuse the app, including attempting to interfere with its normal operation, reverse-engineer its services, or use it to submit unlawful, misleading, or harmful content.

6. Third-Party Data and Services

Market prices, weather forecasts, satellite imagery, and government scheme information are sourced from third parties and may not always be complete, accurate, or up to date.

7. Limitation of Liability

To the maximum extent permitted by law, KISANAI and its developers are not liable for any indirect, incidental, or consequential damages, including crop loss or financial loss, arising from your use of the app.

8. Changes to the App and Terms

We may update, suspend, or discontinue features of KISANAI, and may revise these Terms from time to time. Continued use of the app after changes take effect constitutes acceptance of the updated Terms.

9. Termination

We may suspend or terminate access to the app for any user who violates these Terms.

10. Contact Us

For questions about these Terms, contact us at support@kisanai.app.
''';
