import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'service_locator.dart';

// Onboarding screens
import 'presentation/screens/onboarding/welcome_screen.dart';
import 'presentation/screens/onboarding/consent_screen.dart';
import 'presentation/screens/onboarding/sms_permission_screen.dart';
import 'presentation/screens/onboarding/name_setup_screen.dart';
import 'presentation/screens/onboarding/income_setup_screen.dart';
import 'presentation/screens/onboarding/budget_setup_screen.dart';
import 'presentation/screens/onboarding/pin_setup_screen.dart';
import 'presentation/screens/onboarding/ready_screen.dart';

// Lock screen
import 'presentation/screens/lock/app_lock_screen.dart';

// Main shell (your existing ShellScreen with bottom nav)
import 'presentation/screens/shell_screen.dart';

// Tab screens
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/transactions/transactions_screen.dart';
import 'presentation/screens/transactions/review_transactions_screen.dart';
import 'presentation/screens/insights/insights_screen.dart';
import 'presentation/screens/insights/monthly_digest_screen.dart';
import 'presentation/screens/subscriptions/subscriptions_screen.dart';
import 'presentation/screens/settings/settings_screen.dart';
import 'presentation/screens/settings/privacy_dashboard_screen.dart';
import 'presentation/screens/settings/ai_assistant_screen.dart';
import 'presentation/screens/settings/data_portability_screen.dart';

class AppRouter {
// Onboarding Routes
  static const String onboardingWelcome = '/onboarding/welcome';
  static const String onboardingConsent = '/onboarding/consent';
  static const String onboardingSms = '/onboarding/sms-permission';
  static const String onboardingName = '/onboarding/name-setup';
  static const String onboardingIncome = '/onboarding/income-setup';
  static const String onboardingBudget = '/onboarding/budget-setup';
  static const String onboardingPinSetup = '/onboarding/pin-setup';
  static const String onboardingReady = '/onboarding/ready';

  // Main shell tab routes
  static const String home = '/home';
  static const String transactions = '/transactions';
  static const String insights = '/insights';
  static const String subscriptions = '/subscriptions';
  static const String settings = '/settings';
  static const String comingSoon = '/settings/coming-soon';

  // ── Lock ───────────────────────────────────────────────────────────────────
  static const String lock = '/lock';

  // Runtime lock state — set by lifecycle observer in main.dart
  static bool _isLocked = false;
  static void lockApp() => _isLocked = true;
  static void unlockApp() => _isLocked = false;

  // ── Router ─────────────────────────────────────────────────────────────────
  static final router = GoRouter(
    initialLocation: home,
    redirect: (context, state) {
      final bool onboardingComplete =
          ServiceLocator.hiveConfigStore.onboardingComplete;
      final bool isOnboardingRoute = state.uri.path.startsWith('/onboarding');
      final bool isLockRoute = state.uri.path == lock;

      // Lock guard - highest priority
      if (_isLocked &&
          !isLockRoute &&
          onboardingComplete &&
          ServiceLocator.hiveConfigStore.hasPin) {
        return lock;
      }

      // Send new users to onboarding
      if (!onboardingComplete && !isOnboardingRoute) {
        return onboardingWelcome;
      }

      // Don't let already-onboarded users revisit onboarding
      if (onboardingComplete && isOnboardingRoute) {
        if (state.uri.path == onboardingIncome ||
            state.uri.path == onboardingBudget) {
          return null;
        }
        return home;
      }

      return null;
    },
    routes: [
      // ── Lock screen ──────────────────────────────────────────────────────
      GoRoute(
        path: lock,
        pageBuilder: (context, state) => _fadeTransition(
          context: context,
          state: state,
          child: AppLockScreen(
            onUnlocked: () {
              AppRouter.unlockApp();
              context.go(home);
            },
          ),
        ),
      ),

      // ── Onboarding flow ──────────────────────────────────────────────────
      GoRoute(
        path: onboardingWelcome,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const WelcomeScreen()),
      ),
      GoRoute(
        path: onboardingConsent,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const ConsentScreen()),
      ),
      GoRoute(
        path: onboardingSms,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const SmsPermissionScreen()),
      ),
      GoRoute(
        path: onboardingName,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const NameSetupScreen()),
      ),
      GoRoute(
        path: onboardingIncome,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const IncomeSetupScreen()),
      ),
      GoRoute(
        path: onboardingBudget,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const BudgetSetupScreen()),
      ),
      GoRoute(
        path: onboardingPinSetup,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const PinSetupScreen()),
      ),
      GoRoute(
        path: onboardingReady,
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const ReadyScreen()),
      ),

      // Sub-routes (push on top of shell)
      GoRoute(
        path: '$transactions/review',
        pageBuilder: (context, state) => _fadeTransition(
            context: context,
            state: state,
            child: const ReviewTransactionsScreen()),
      ),
      GoRoute(
        path: '$insights/monthly-digest',
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const MonthlyDigestScreen()),
      ),
      GoRoute(
        path: '$settings/privacy',
        pageBuilder: (context, state) => _fadeTransition(
            context: context,
            state: state,
            child: const PrivacyDashboardScreen()),
      ),
      GoRoute(
        path: '$settings/ai-assistant',
        pageBuilder: (context, state) => _fadeTransition(
            context: context, state: state, child: const AiAssistantScreen()),
      ),
      GoRoute(
        path: comingSoon,
        pageBuilder: (context, state) => _fadeTransition(
            context: context,
            state: state,
            child: const DataPortabilityScreen()),
      ),

      // Main shell with bottom navigation
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: home,
                pageBuilder: (context, state) => _fadeTransition(
                    context: context, state: state, child: const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: transactions,
                pageBuilder: (context, state) => _fadeTransition(
                    context: context,
                    state: state,
                    child: const TransactionsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: insights,
                pageBuilder: (context, state) => _fadeTransition(
                    context: context,
                    state: state,
                    child: const InsightsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: subscriptions,
                pageBuilder: (context, state) => _fadeTransition(
                    context: context,
                    state: state,
                    child: const SubscriptionsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: settings,
                pageBuilder: (context, state) => _fadeTransition(
                    context: context,
                    state: state,
                    child: const SettingsScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  static Page<void> _fadeTransition({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}
