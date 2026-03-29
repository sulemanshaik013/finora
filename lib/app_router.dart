import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/transactions/transactions_screen.dart';
import 'presentation/screens/transactions/review_transactions_screen.dart';
import 'presentation/screens/insights/insights_screen.dart';
import 'presentation/screens/insights/monthly_digest_screen.dart';
import 'presentation/screens/settings/settings_screen.dart';
import 'presentation/screens/settings/privacy_dashboard_screen.dart';
import 'presentation/screens/settings/ai_assistant_screen.dart';
import 'presentation/screens/settings/data_portability_screen.dart';
import 'presentation/screens/shell_screen.dart';
import 'presentation/screens/onboarding/welcome_screen.dart';
import 'presentation/screens/onboarding/sms_permission_screen.dart';
import 'presentation/screens/onboarding/name_setup_screen.dart';
import 'presentation/screens/onboarding/income_setup_screen.dart';
import 'presentation/screens/onboarding/budget_setup_screen.dart';
import 'presentation/screens/onboarding/ready_screen.dart';
import 'service_locator.dart';

class AppRouter {
  static const String root = '/';
  
  // Onboarding Routes
  static const String onboardingWelcome = '/onboarding/welcome';
  static const String onboardingSms = '/onboarding/sms-permission';
  static const String onboardingName = '/onboarding/name-setup';
  static const String onboardingIncome = '/onboarding/income-setup';
  static const String onboardingBudget = '/onboarding/budget-setup';
  static const String onboardingReady = '/onboarding/ready';

  // Main Shell Routes
  static const String home = '/home';
  static const String transactions = '/transactions';
  static const String insights = '/insights';
  static const String settings = '/settings';
  static const String comingSoon = '/settings/coming-soon';

  static CustomTransitionPage<T> _fadeTransition<T>({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 0.05); // slight slide up
        const end = Offset.zero;
        final curve = CurveTween(curve: Curves.easeOutCubic);
        final tween = Tween(begin: begin, end: end).chain(curve);
        final offsetAnimation = animation.drive(tween);
        
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetAnimation,
            child: child,
          ),
        );
      },
    );
  }

  static final router = GoRouter(
    initialLocation: ServiceLocator.hiveConfigStore.onboardingComplete ? home : onboardingWelcome,
    redirect: (context, state) {
      final bool onboardingComplete = ServiceLocator.hiveConfigStore.onboardingComplete;
      final bool isOnboardingRoute = state.uri.path.startsWith('/onboarding');

      if (!onboardingComplete && !isOnboardingRoute) {
        return onboardingWelcome;
      }
      
      if (onboardingComplete && isOnboardingRoute) {
        if (state.uri.path == onboardingIncome || state.uri.path == onboardingBudget) {
          return null; // allow access
        }
        return home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: onboardingWelcome,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const WelcomeScreen()),
      ),
      GoRoute(
        path: onboardingSms,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const SmsPermissionScreen()),
      ),
      GoRoute(
        path: onboardingName,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const NameSetupScreen()),
      ),
      GoRoute(
        path: onboardingIncome,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const IncomeSetupScreen()),
      ),
      GoRoute(
        path: onboardingBudget,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const BudgetSetupScreen()),
      ),
      GoRoute(
        path: onboardingReady,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const ReadyScreen()),
      ),
      GoRoute(
        path: '$transactions/review',
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const ReviewTransactionsScreen()),
      ),
      GoRoute(
        path: '$insights/monthly-digest',
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const MonthlyDigestScreen()),
      ),
      GoRoute(
        path: '$settings/privacy',
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const PrivacyDashboardScreen()),
      ),
      GoRoute(
        path: comingSoon,
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const DataPortabilityScreen()),
      ),
      GoRoute(
        path: '$settings/ai-assistant',
        pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const AiAssistantScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: home,
                pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: transactions,
                pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const TransactionsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: insights,
                pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const InsightsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: settings,
                pageBuilder: (context, state) => _fadeTransition(context: context, state: state, child: const SettingsScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
