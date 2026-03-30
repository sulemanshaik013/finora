import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';
import 'onboarding_layout.dart';

class ReadyScreen extends StatefulWidget {
  const ReadyScreen({super.key});

  @override
  State<ReadyScreen> createState() => _ReadyScreenState();
}

class _ReadyScreenState extends State<ReadyScreen> {
  @override
  void initState() {
    super.initState();
    // Start scanning in the background as soon as they reach this screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().scanSms();
    });
  }

  Future<void> _completeOnboarding(BuildContext context) async {
    await ServiceLocator.hiveConfigStore.setOnboardingComplete(true);
    ServiceLocator.pulseService.start();
    if (mounted) {
      context.go(AppRouter.home); // Replaces stack
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      showBack: false,
      preventBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.elevatedSurfaceColor,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.borderColor, width: 2),
            ),
            child: const Icon(
              Icons.check_circle,
              color: AppTheme.accentAmber,
              size: 72,
            ),
          ),
          const SizedBox(height: 32),
          Text('You\'re all set!', style: AppTextStyles.displayLarge),
          const SizedBox(height: 16),
          Text(
            'Fynnix is now watching your finances locally. No data leaves your device, ever.',
            style:
                AppTextStyles.bodyLarge.copyWith(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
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
              onPressed: () => _completeOnboarding(context),
              child: const Text('Start My Financial Journey',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'PRIVACY FIRST · LOCAL ONLY',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppTheme.textMuted,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
