import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';
import 'onboarding_layout.dart';

class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _agreed = false;
  bool _saving = false;

  Future<void> _proceed() async {
    if (!_agreed) return;
    setState(() => _saving = true);
    await ServiceLocator.hiveConfigStore.setPrivacyConsent(true);
    if (mounted) context.push(AppRouter.onboardingSms);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 1),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.accentAmber.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.privacy_tip_outlined,
                color: AppTheme.accentAmber, size: 36),
          ),
          const SizedBox(height: 28),
          Text('Your data belongs to you', style: AppTextStyles.headingLarge),
          const SizedBox(height: 12),
          Text(
            'Before we begin, here is exactly what Fynnix does with your data.',
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),

          _consentPoint(
            icon: Icons.sms_outlined,
            title: 'What we collect',
            body: 'Bank SMS alerts — merchant name, amount, and date. '
                'Nothing else.',
          ),
          const SizedBox(height: 16),
          _consentPoint(
            icon: Icons.phone_android_outlined,
            title: 'Where it lives',
            body: 'Encrypted on this device only. '
                'Nothing is uploaded to any server.',
          ),
          const SizedBox(height: 16),
          _consentPoint(
            icon: Icons.track_changes_outlined,
            title: 'Why we use it',
            body: 'Solely to show you spending insights. '
                'Not sold. Not shared. Not analysed externally.',
          ),
          const SizedBox(height: 16),
          _consentPoint(
            icon: Icons.delete_outline,
            title: 'Your right to delete',
            body: 'Settings → Privacy Dashboard → Delete All Data. '
                'Instant. Irreversible.',
          ),

          const Spacer(flex: 2),

          // Explicit consent checkbox
          GestureDetector(
            onTap: () => setState(() => _agreed = !_agreed),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: _agreed ? AppTheme.accentAmber : Colors.transparent,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color:
                          _agreed ? AppTheme.accentAmber : AppTheme.borderColor,
                      width: 1.5,
                    ),
                  ),
                  child: _agreed
                      ? const Icon(Icons.check, color: Colors.black, size: 14)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppTheme.textSecondary),
                      children: [
                        const TextSpan(
                          text: 'I understand and consent to Fynnix processing '
                              'my SMS data locally on this device for the '
                              'purpose of financial awareness. ',
                        ),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: AppTextStyles.bodyMedium.copyWith(
                              color: AppTheme.accentAmber,
                              decoration: TextDecoration.underline),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              // TODO: open in-app privacy policy page
                            },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_agreed && !_saving) ? _proceed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                disabledBackgroundColor: AppTheme.accentAmber.withOpacity(0.3),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
              ),
              child: _saving
                  ? const CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)
                  : const Text('I agree, continue',
                      style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _consentPoint({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.elevatedSurfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Icon(icon, color: AppTheme.accentAmber, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.bodyLarge),
              const SizedBox(height: 2),
              Text(body,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppTheme.textSecondary, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}
