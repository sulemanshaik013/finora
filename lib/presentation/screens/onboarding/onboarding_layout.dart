import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class OnboardingLayout extends StatelessWidget {
  final Widget child;
  final bool showBack;
  final bool preventBack;

  const OnboardingLayout({
    super.key,
    required this.child,
    this.showBack = true,
    this.preventBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !preventBack,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !preventBack && context.canPop()) {
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: showBack && context.canPop()
              ? IconButton(
                  icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
                  onPressed: () {
                    if (!preventBack) {
                      context.pop();
                    }
                  },
                )
              : null,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: child,
          ),
        ),
      ),
    );
  }
}
