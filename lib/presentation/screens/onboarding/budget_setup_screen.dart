import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/budget.dart';
import '../../../service_locator.dart';
import 'package:provider/provider.dart';
import '../../providers/budget_provider.dart';
import 'onboarding_layout.dart';

class BudgetSetupScreen extends StatefulWidget {
  const BudgetSetupScreen({super.key});

  @override
  State<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends State<BudgetSetupScreen> {
  final Map<int, TextEditingController> _controllers = {};
  final Map<int, Budget> _existingBudgetsMap = {};
  List<Category> _categories = [];
  bool _isLoading = true;

  // Suggested defaults as per prompt
  final Map<int, double> _suggestedAmounts = {
    1: 8000, // Food
    2: 4000, // Transport
    3: 15000, // Rent
    4: 5000, // Entertainment
    5: 2000, // Subscriptions
    6: 8000, // Shopping
    7: 3000, // Health
  };

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await ServiceLocator.categoryRepository.getAll();
    final existingBudgets = await ServiceLocator.budgetRepository.getAll();

    if (mounted) {
      setState(() {
        _categories = categories.where((c) => c.id != 8).toList();

        for (final cat in _categories) {
          // 1. Try to find an existing budget in the DB
          final existing = existingBudgets.firstWhere(
            (b) => b.categoryId == cat.id,
            orElse: () =>
                Budget(categoryId: cat.id, monthlyLimit: -1.0, limitAmount: 0),
          );

          if (existing.monthlyLimit >= 0) {
            _existingBudgetsMap[cat.id] = existing;
          }

          double initialAmount = 0;
          if (existing.monthlyLimit >= 0) {
            // Use existing value from DB
            initialAmount = existing.monthlyLimit;
          } else {
            // Use suggested default as fallback
            initialAmount = _suggestedAmounts[cat.id] ?? 0;
          }

          _controllers[cat.id] = TextEditingController(
            text: initialAmount > 0 ? initialAmount.toInt().toString() : '',
          );
        }
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveBudgets() async {
    for (final cat in _categories) {
      final text = _controllers[cat.id]?.text.replaceAll(',', '') ?? '';
      final amount = double.tryParse(text) ?? 0;

      final existing = _existingBudgetsMap[cat.id];
      final budget = Budget(
        categoryId: cat.id,
        monthlyLimit: amount,
        currentSpent: existing?.currentSpent ?? 0,
        limitAmount: 0,
      );

      if (existing != null) {
        budget.id = existing.id;
      }

      await ServiceLocator.budgetRepository.save(budget);
    }

    if (mounted) {
      // Notify the provider to refresh UI
      Provider.of<BudgetProvider>(context, listen: false).refresh();
      if (ServiceLocator.hiveConfigStore.onboardingComplete) {
        context.pop();
      } else {
        context.push(AppRouter.onboardingPinSetup);
      }
    }
  }

  void _skip() {
    if (ServiceLocator.hiveConfigStore.onboardingComplete) {
      context.pop();
    } else {
      context.push(AppRouter.onboardingPinSetup);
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
          // Progress bar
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
              ],
            ),
          const SizedBox(height: 32),
          Text('Set your limits', style: AppTextStyles.headingLarge),
          const SizedBox(height: 12),
          Text(
            'We\'ve set some healthy targets based on typical averages. Adjust them to fit your lifestyle.',
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.accentAmber))
                : _categories.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.category_outlined,
                                size: 48, color: AppTheme.textMuted),
                            const SizedBox(height: 16),
                            Text('Initializing categories...',
                                style: AppTextStyles.bodyLarge),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: _categories.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          return _BudgetSetupRow(
                            category: cat,
                            controller: _controllers[cat.id]!,
                          );
                        },
                      ),
          ),
          const SizedBox(height: 16),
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
              onPressed: _saveBudgets,
              child: Text(isSettingsMode ? 'Save' : 'Next',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          if (!isSettingsMode) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _skip,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Skip for now',
                    style: TextStyle(fontWeight: FontWeight.w500)),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _BudgetSetupRow extends StatelessWidget {
  final Category category;
  final TextEditingController controller;

  const _BudgetSetupRow({
    required this.category,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: category.color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              IconData(category.iconCodepoint, fontFamily: 'MaterialIcons'),
              color: category.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              category.name,
              style:
                  AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 100,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style:
                  AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                prefixText: '₹ ',
                prefixStyle:
                    AppTextStyles.bodyLarge.copyWith(color: AppTheme.textMuted),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.borderColor),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.accentAmber),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
