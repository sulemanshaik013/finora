import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';

class CategoryMappingScreen extends StatelessWidget {
  const CategoryMappingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // This will eventually load overrides from CategoryRepository
    final List<Map<String, dynamic>> dummyOverrides = [
      {'merchant': 'Zomato', 'category': 'Food'},
      {'merchant': 'Uber', 'category': 'Transport'},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Category Mapping', style: AppTextStyles.headingSmall),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Custom rules for mapping specific merchants to categories.',
              style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary),
            ),
          ),
          Expanded(
            child: dummyOverrides.isEmpty
                ? Center(
                    child: Text(
                      'No custom rules defined.',
                      style: AppTextStyles.bodyLarge.copyWith(color: AppTheme.textMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: dummyOverrides.length,
                    itemBuilder: (context, index) {
                      final item = dummyOverrides[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['merchant']!, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                                Text('Maps to ${item['category']}', style: AppTextStyles.bodySmall.copyWith(color: AppTheme.textSecondary)),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRed),
                              onPressed: () {
                                // Delete logic
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
