import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String heading;
  final String subtext;
  final Widget? ctaButton;

  const EmptyState({
    super.key,
    required this.icon,
    required this.heading,
    required this.subtext,
    this.ctaButton,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppTheme.elevatedSurfaceColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.textMuted, size: 48),
          ),
          const SizedBox(height: 24),
          Text(heading, style: AppTextStyles.headingMedium),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48.0),
            child: Text(
              subtext,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          if (ctaButton != null) ...[
            const SizedBox(height: 32),
            ctaButton!,
          ],
        ],
      ),
    );
  }
}
