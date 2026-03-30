import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'onboarding_layout.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  void _showHowItWorks() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.elevatedSurfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.cardRadius)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How Fynnix Works', style: AppTextStyles.headingMedium),
              const SizedBox(height: 16),
              _buildBullet(
                  'All your data stays exclusively on this device. No servers.'),
              const SizedBox(height: 12),
              _buildBullet(
                  'Fynnix automatically reads bank SMS alerts to track spending.'),
              const SizedBox(height: 12),
              _buildBullet(
                  'Get AI-driven insights without exposing your transaction history to the cloud.'),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentAmber,
                    foregroundColor: AppTheme.backgroundColor,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.chipRadius)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBullet(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 6.0, right: 12.0),
          child: Icon(Icons.circle, size: 8, color: AppTheme.accentAmber),
        ),
        Expanded(
          child: Text(text,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppTheme.textSecondary)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      showBack: false,
      preventBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Center(
            child: SvgPicture.asset(
              'assets/images/fynnix_logo.svg',
              height: 180,
              width: 180,
            ),
          ),
          const Spacer(),
          const _FeatureRow(
            icon: Icons.shield_outlined,
            title: 'Privacy First',
            subtitle: 'No servers. Your data stays on your device.',
          ),
          const SizedBox(height: 24),
          const _FeatureRow(
            icon: Icons.chat_bubble_outline,
            title: 'Automated via SMS',
            subtitle: 'Tracks expenses securely from bank alerts.',
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () {
                context.push(AppRouter.onboardingConsent);
              },
              child: const Text('Get started',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _showHowItWorks,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('How it works',
                  style: TextStyle(fontWeight: FontWeight.w500)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureRow(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.elevatedSurfaceColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.accentAmber, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}
