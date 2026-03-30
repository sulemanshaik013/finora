import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';
import 'onboarding_layout.dart';

class SmsPermissionScreen extends StatefulWidget {
  const SmsPermissionScreen({super.key});

  @override
  State<SmsPermissionScreen> createState() => _SmsPermissionScreenState();
}

class _SmsPermissionScreenState extends State<SmsPermissionScreen> {
  Future<void> _requestPermission() async {
    // Request SMS and Notification permissions
    final Map<Permission, PermissionStatus> statuses = await [
      Permission.sms,
      Permission.notification,
    ].request();

    final smsGranted = statuses[Permission.sms]?.isGranted ?? false;

    // We navigate forward regardless of whether they granted or denied,
    // storing the actual result in the Hive config store.
    await ServiceLocator.hiveConfigStore.setSmsPermissionGranted(smsGranted);
    
    if (mounted) {
      context.push(AppRouter.onboardingName); // Moving to Step 3: Name Setup
    }
  }

  void _skipPermission() {
    context.push(AppRouter.onboardingIncome);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.elevatedSurfaceColor,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 100,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentAmber,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.phone_android, color: AppTheme.backgroundColor, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: 80,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 48),
          Text('Read your bank alerts', style: AppTextStyles.headingLarge),
          const SizedBox(height: 16),
          Text(
            'To automatically classify your transactions, Fynnix needs permission to securely read bank SMS alerts. Nothing is uploaded to any server.',
            style: AppTextStyles.bodyLarge.copyWith(color: AppTheme.textSecondary),
          ),
          const Spacer(flex: 2),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _requestPermission,
              child: const Text('Allow SMS access', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _skipPermission,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text("I'll add manually", style: TextStyle(fontWeight: FontWeight.w500)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
