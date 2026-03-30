import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../service_locator.dart';
import 'onboarding_layout.dart';

class IncomeSetupScreen extends StatefulWidget {
  const IncomeSetupScreen({super.key});

  @override
  State<IncomeSetupScreen> createState() => _IncomeSetupScreenState();
}

class _IncomeSetupScreenState extends State<IncomeSetupScreen> {
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _controller = TextEditingController();
  double _amount = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    
    // Initialize amount if it exists in UserProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final currentIncome = Provider.of<UserProvider>(context, listen: false).monthlyIncome;
        if (currentIncome > 0) {
          setState(() {
            _amount = currentIncome;
            _controller.text = currentIncome.toInt().toString();
          });
        }
      }
    });

    // Auto-focus after a short delay to allow screen transition
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _controller.text.replaceAll(',', '');
    setState(() {
      _amount = double.tryParse(text) ?? 0;
    });
  }

  Future<void> _onNext() async {
    if (_amount > 0) {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.updateMonthlyIncome(_amount);
      
      if (mounted) {
        if (ServiceLocator.hiveConfigStore.onboardingComplete) {
          context.pop();
        } else {
          context.push(AppRouter.onboardingBudget);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSettingsMode = ServiceLocator.hiveConfigStore.onboardingComplete;
    
    return OnboardingLayout(
      showBack: isSettingsMode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // Progress bar (hide in settings mode)
          if (!isSettingsMode)
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.accentAmber,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.elevatedSurfaceColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.elevatedSurfaceColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Text(isSettingsMode ? 'Update monthly income' : 'What is your monthly income?', style: AppTextStyles.headingLarge),
          const SizedBox(height: 16),
          Text(
            'This helps Fynnix calculate your savings rate and suggest realistic budgets. You can change this later.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              _focusNode.requestFocus();
            },
            child: Center(
              child: Text(
                CurrencyFormatter.formatAmount(_amount),
                style: AppTextStyles.displayLarge.copyWith(
                  color: _amount > 0 ? AppTheme.accentAmber : AppTheme.textMuted,
                  fontSize: 48,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // Hidden TextField to capture keyboard input
          Opacity(
            opacity: 0,
            child: IgnorePointer(
              child: SizedBox(
                height: 0,
                width: 0,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _amount > 0 ? AppTheme.accentAmber : AppTheme.elevatedSurfaceColor,
                foregroundColor: _amount > 0 ? AppTheme.backgroundColor : AppTheme.textMuted,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _amount > 0 ? _onNext : null,
              child: Text(isSettingsMode ? 'Save' : 'Next', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
