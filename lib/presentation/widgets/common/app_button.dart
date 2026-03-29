import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isPrimary;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isPrimary) {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accentAmber,
          foregroundColor: AppTheme.backgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          disabledBackgroundColor: AppTheme.elevatedSurfaceColor,
          disabledForegroundColor: AppTheme.textMuted,
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: AppTheme.backgroundColor, strokeWidth: 2.5),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
      );
    } else {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.textPrimary,
          side: const BorderSide(color: AppTheme.borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: AppTheme.accentAmber, strokeWidth: 2.5),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
      );
    }
  }
}
