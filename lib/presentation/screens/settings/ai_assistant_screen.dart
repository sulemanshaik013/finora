import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';

class AiAssistantScreen extends StatelessWidget {
  const AiAssistantScreen({super.key});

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
        title: Text('Fynnix Assistant', style: AppTextStyles.headingSmall),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chat_bubble_outline,
                          color: AppTheme.accentAmber, size: 48),
                    ),
                    const SizedBox(height: 24),
                    Text('AI Chat Coming Soon',
                        style: AppTextStyles.headingLarge,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    Text(
                      'Soon you\'ll be able to ask questions like "How much did I spend on coffee last month?" or "Can I afford a new phone?"',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppTheme.textSecondary, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // TextField pinned at bottom (disabled/placeholder)
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: TextField(
              enabled: false,
              decoration: InputDecoration(
                hintText: 'Ask Fynnix anything...',
                hintStyle: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.textMuted),
                filled: true,
                fillColor: AppTheme.elevatedSurfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.borderColor),
                ),
                suffixIcon: const IconButton(
                  onPressed: null,
                  icon: Icon(Icons.send, color: AppTheme.textMuted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
