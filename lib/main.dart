import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'service_locator.dart';
import 'app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/constants/category_constants.dart';
import 'core/utils/app_logger.dart';
import 'data/local/isar_database.dart';
import 'domain/models/category.dart'; // required for isar.categorys extension
import 'presentation/providers/transaction_provider.dart';
import 'presentation/providers/insight_provider.dart';
import 'presentation/providers/budget_provider.dart';
import 'presentation/providers/account_provider.dart';
import 'presentation/providers/user_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Service Locator (Hive + Isar + all services)
  await ServiceLocator.init();

  // 2. Seed default categories if this is a fresh install
  if (!ServiceLocator.hiveConfigStore.categoriesSeeded) {
    await _seedCategories();
  }

  // 3. Run the app
  runApp(const FynnixApp());

  // 4. Fire-and-forget background SMS sync (only if onboarding is done)
  //    We do this AFTER runApp so the first frame isn't blocked.
  if (ServiceLocator.hiveConfigStore.onboardingComplete) {
    _triggerBackgroundSmsSync();
    ServiceLocator.pulseService.start();
  }
}

/// Seeds the built-in category list on first launch.
Future<void> _seedCategories() async {
  try {
    final isar = await IsarDatabase.getInstance();
    final categories = CategoryConstants.seedCategories;
    await isar.writeTxn(() async {
      await isar.categorys.putAll(categories);
    });
    await ServiceLocator.hiveConfigStore.setCategoriesSeeded(true);
    AppLogger.debug('main: default categories seeded');
  } catch (e, stack) {
    AppLogger.error('main: failed to seed categories', e, stack);
  }
}

/// Kicks off the SMS ingestion pipeline in the background.
/// Wrapped in try/catch so the app never crashes here.
void _triggerBackgroundSmsSync() {
  // Delay 3 seconds so the first frame renders before any DB work starts
  Future.delayed(const Duration(seconds: 3), () {
    ServiceLocator.smsIngestionService.syncFromInbox().then((result) {
      AppLogger.debug('main: background SMS sync complete — $result');
    }).catchError((e, stack) {
      AppLogger.error('main: background SMS sync error', e, stack);
    });
  });
}

class FynnixApp extends StatefulWidget {
  const FynnixApp({super.key});

  @override
  State<FynnixApp> createState() => _FynnixAppState();
}

class _FynnixAppState extends State<FynnixApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When user presses Home button or switches apps — lock the app
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      AppRouter.lockApp();
      AppRouter.router
          .refresh(); // tells the router to re-run its redirect guard
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => InsightProvider()),
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
