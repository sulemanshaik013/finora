import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';

class MonthlyDigestScreen extends StatelessWidget {
  const MonthlyDigestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Monthly Review', style: AppTextStyles.headingSmall),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overview card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.elevatedSurfaceColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('March Overview', style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary)),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('₹ 42,500', style: AppTextStyles.displayLarge.copyWith(color: AppTheme.accentAmber)),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text('+₹ 12,400 vs Feb', style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.successGreen, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Savings Rate', style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textMuted)),
                      Text('24%', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      value: 0.24,
                      backgroundColor: AppTheme.surfaceColor, // darker background for meter
                      color: AppTheme.successGreen, // filled portion
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            Text('KEY INSIGHTS', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted, letterSpacing: 1.0)),
            const SizedBox(height: 16),
            
            // Key Insights List
            _buildDigestCard(
              title: "Great job keeping Food below budget",
              body: "You saved ₹3,200 compared to your usual dining out expenses this week.",
              icon: Icons.arrow_upward,
              color: AppTheme.successGreen,
            ),
            _buildDigestCard(
              title: "Amazon is your top merchant",
              body: "You've spent ₹14,500 across 6 orders this month.",
              icon: Icons.info_outline,
              color: AppTheme.accentAmber,
            ),
            _buildDigestCard(
              title: "Weekend spending spiked 40%",
              body: "Saturdays account for almost half of your weekly discretionary spend.",
              icon: Icons.call_made,
              color: AppTheme.dangerRed,
            ),
            
            const SizedBox(height: 32),
            
            // Summary paragraph
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '"Overall, you are maintaining a healthy savings rate of 24%. However, weekend spending on entertainment and dining out has spiked recently. Setting a stricter weekend budget could increase your savings to over 30% next month."',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                  fontStyle: FontStyle.italic,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDigestCard({required String title, required String body, required IconData icon, required Color color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text(body, style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
