import 'package:flutter/material.dart';

import '../l10n/app_locale.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Wraps a feature screen and blocks it behind a "sign in required" view
/// when the current session is a guest ("Continue as Guest") session.
///
/// Guests are allowed to browse most of the app, but a few features that
/// need a real farmer account (Market Prices, Scan, Govt Schemes) are
/// gated here — regardless of whether the farmer reached the screen via
/// a bottom-nav tab or a quick-action card, since both wrap their
/// destination in this same widget.
class GuestGate extends StatelessWidget {
  final Widget child;

  /// Translation key for the feature's short name (e.g. 'action_scan_plant'),
  /// shown in the "sign in to use X" message. These keys already exist for
  /// every supported locale since they're reused from the quick-action grid.
  final String featureLabelKey;

  const GuestGate({super.key, required this.child, required this.featureLabelKey});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.isGuest(),
      builder: (context, snapshot) {
        // While we don't yet know (first frame), show the real screen's
        // shell rather than a flash of the locked view — guests are the
        // minority case and getCurrentUser/isGuest resolve almost
        // instantly since it's just local storage.
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == true) {
          return _GuestLockedView(featureLabelKey: featureLabelKey);
        }
        return child;
      },
    );
  }
}

class _GuestLockedView extends StatelessWidget {
  final String featureLabelKey;
  const _GuestLockedView({required this.featureLabelKey});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final featureName = context.tr(featureLabelKey);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: canPop
          ? AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                onPressed: () => Navigator.of(context).pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_outline, color: AppColors.onPrimaryContainer, size: 40),
                ),
                const SizedBox(height: 24),
                Text(
                  'Sign in to use $featureName',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineLg().copyWith(fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  'Guests can browse KISANAI, but $featureName needs a farmer account so your data can be saved.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMd(),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('Login'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Register'),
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
