import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';
import '../onboarding/onboarding_layout.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _firstPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _firstPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    final pin = _firstPinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() => _errorText = 'PIN must be exactly 4 digits.');
      return;
    }
    if (pin != confirm) {
      setState(() => _errorText = 'PINs do not match. Try again.');
      return;
    }

    setState(() => _isSaving = true);
    await ServiceLocator.hiveConfigStore.setPin(pin);
    if (mounted) context.push(AppRouter.onboardingReady);
  }

  void _skip() => context.push(AppRouter.onboardingReady);

  @override
  Widget build(BuildContext context) {
    return OnboardingLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.accentAmber.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline,
                color: AppTheme.accentAmber, size: 40),
          ),
          const SizedBox(height: 32),
          Text('Protect your finances', style: AppTextStyles.headingLarge),
          const SizedBox(height: 12),
          Text(
            'Set a 4-digit PIN to lock the app. Your data is already encrypted — '
            'this adds an extra layer so no one else can open Fynnix on your device.',
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 32),
          _buildPinField('Create PIN', _firstPinController),
          const SizedBox(height: 16),
          _buildPinField('Confirm PIN', _confirmPinController),
          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Text(_errorText!,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.dangerRed)),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveAndContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
              ),
              child: _isSaving
                  ? const CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)
                  : const Text('Set PIN', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _skip,
              child: Text('Skip for now',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppTheme.textSecondary)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildPinField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.labelSmall
                .copyWith(color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          style: AppTextStyles.headingMedium
              .copyWith(letterSpacing: 8, color: AppTheme.textPrimary),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: AppTheme.elevatedSurfaceColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide: const BorderSide(color: AppTheme.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide: const BorderSide(color: AppTheme.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide:
                  const BorderSide(color: AppTheme.accentAmber, width: 1.5),
            ),
          ),
          onChanged: (_) => setState(() => _errorText = null),
        ),
      ],
    );
  }
}
