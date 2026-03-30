import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';
import 'onboarding_layout.dart';

class NameSetupScreen extends StatefulWidget {
  const NameSetupScreen({super.key});

  @override
  State<NameSetupScreen> createState() => _NameSetupScreenState();
}

class _NameSetupScreenState extends State<NameSetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      final valid = _nameController.text.trim().length >= 2;
      if (valid != _isValid) {
        setState(() => _isValid = valid);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleNext() async {
    if (_isValid) {
      await ServiceLocator.hiveConfigStore.setUserName(_nameController.text.trim());
      if (mounted) {
        context.push(AppRouter.onboardingIncome);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 48),
          // Progress bar simplified
          Row(
            children: [
              Expanded(child: Container(height: 4, decoration: BoxDecoration(color: AppTheme.accentAmber, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(width: 8),
              Expanded(child: Container(height: 4, decoration: BoxDecoration(color: AppTheme.accentAmber, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(width: 8),
              Expanded(child: Container(height: 4, decoration: BoxDecoration(color: AppTheme.borderColor, borderRadius: BorderRadius.circular(2)))),
            ],
          ),
          const SizedBox(height: 48),
          Text('What should we call you?', style: AppTextStyles.headingLarge),
          const SizedBox(height: 16),
          Text(
            "This is how Fynnix will address you. It's stored only on your device.",
            style: AppTextStyles.bodyLarge.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 48),
          TextField(
            controller: _nameController,
            autofocus: true,
            style: AppTextStyles.displayLarge.copyWith(color: AppTheme.accentAmber),
            decoration: InputDecoration(
              hintText: 'Your name',
              hintStyle: AppTextStyles.displayLarge.copyWith(color: AppTheme.textMuted),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _handleNext(),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isValid ? AppTheme.accentAmber : AppTheme.elevatedSurfaceColor,
                foregroundColor: AppTheme.backgroundColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _isValid ? _handleNext : null,
              child: const Text('Next', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
