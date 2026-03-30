import 'data/local/hive_config_store.dart';
import 'core/services/encryption_service.dart';
import 'domain/repositories/transaction_repository.dart';
import 'domain/repositories/budget_repository.dart';
import 'domain/repositories/category_repository.dart';
import 'domain/repositories/account_repository.dart';
import 'domain/services/sms_parser_service.dart';
import 'domain/services/sms_ingestion_service.dart';
import 'domain/services/categorisation_service.dart';
import 'domain/services/insight_engine.dart';
import 'data/repositories/isar_transaction_repository.dart';
import 'data/repositories/isar_budget_repository.dart';
import 'data/repositories/isar_category_repository.dart';
import 'data/repositories/isar_account_repository.dart';
import 'data/services/on_device_intelligence.dart';
import 'data/services/regex_sms_parser_service.dart';
import 'data/services/telephony_sms_ingestion_service.dart';
import 'data/services/keyword_categorisation_service.dart';
import 'data/services/rule_based_insight_engine.dart';
import 'data/services/local_notification_service.dart';
import 'data/services/pulse_service.dart';
import 'data/services/app_reset_service.dart';
import 'data/services/account_discovery_service.dart';
import 'data/local/isar_database.dart';
import 'data/ml/tflite_sms_classifier.dart';
import 'data/ml/override_engine.dart';
import 'data/ml/feedback_collector.dart';
import 'data/ml/model_update_service.dart';
import 'data/services/hybrid_sms_ingestion_service.dart';

class ServiceLocator {
  static late HiveConfigStore hiveConfigStore;
  static late TransactionRepository transactionRepository;
  static late BudgetRepository budgetRepository;
  static late CategoryRepository categoryRepository;
  static late AccountRepository accountRepository;
  static late SmsParserService smsParserService;
  static late CategorisationService categorisationService;
  static late OnDeviceIntelligence onDeviceIntelligence;
  static late SmsIngestionService smsIngestionService;
  static late InsightEngine insightEngine;
  static late LocalNotificationService localNotificationService;
  static late PulseService pulseService;
  static late AppResetService appResetService;
  static late AccountDiscoveryService accountDiscoveryService;
  static late EncryptionService encryptionService;

  static late TFLiteSmsClassifier classifier;
  static late OverrideEngine overrideEngine;
  static late FeedbackCollector feedbackCollector;
  static late ModelUpdateService modelUpdateService;

  static Future<void> init() async {
    // Local Store (Hive)
    hiveConfigStore = HiveConfigStore();
    await hiveConfigStore.init();

    // Database (Isar)
    final isar = await IsarDatabase.getInstance();

    encryptionService = EncryptionService();
    await encryptionService.initialize();

    // Repositories
    transactionRepository = IsarTransactionRepository(isar);
    budgetRepository = IsarBudgetRepository(isar);
    categoryRepository = IsarCategoryRepository(isar);
    await categoryRepository.seed();
    accountRepository = IsarAccountRepository(isar);

    // Business Services
    smsParserService = RegexSmsParserService();
    categorisationService = KeywordCategorisationService(categoryRepository);
    accountDiscoveryService = AccountDiscoveryService(accountRepository);

    onDeviceIntelligence = OnDeviceIntelligence(
      categoryRepo: categoryRepository,
      txnRepo: transactionRepository,
    );
    await onDeviceIntelligence.initialize();

    // SMS Ingestion Pipeline (wired with all dependencies)
    smsIngestionService = HybridSmsIngestionService(
      classifier: classifier,
      overrides: overrideEngine,
      feedback: feedbackCollector,
      intel: onDeviceIntelligence,
      fallbackCat: categorisationService,
      repository: transactionRepository,
      accountDiscovery: accountDiscoveryService,
    );

    classifier = TFLiteSmsClassifier();
    await classifier
        .initialize(); // loads model from assets (non-blocking if fails)

    overrideEngine = OverrideEngine();
    await overrideEngine.initialize();

    feedbackCollector = FeedbackCollector(hiveConfigStore);

    modelUpdateService = ModelUpdateService(hiveConfigStore, classifier);
    // Fire-and-forget model update check (only if onboarding done):
    if (hiveConfigStore.onboardingComplete) {
      modelUpdateService.checkAndDownload(); // unawaited
    }

    // Notifications
    localNotificationService = LocalNotificationService();
    await localNotificationService.init();

    // Pulse & Insights
    insightEngine = RuleBasedInsightEngine();

    pulseService = PulseService();

    // Utilities
    appResetService = AppResetService(hiveConfigStore);
  }
}
