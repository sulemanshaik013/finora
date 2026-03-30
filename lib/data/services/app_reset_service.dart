import '../local/hive_config_store.dart';
import '../local/isar_database.dart';
import '../../core/utils/app_logger.dart';

class AppResetService {
  final HiveConfigStore _hiveStore;

  AppResetService(this._hiveStore);

  Future<void> wipeAllData() async {
    try {
      AppLogger.debug('AppResetService: Starting full data wipe...');

      // Wipe Isar Database
      final isar = await IsarDatabase.getInstance();
      await isar.writeTxn(() async {
        await isar.clear();
      });
      AppLogger.debug('AppResetService: Isar wiped.');

      // Delete the encryption key from the platform keystore
      //    so a reinstall / re-onboard generates a fresh key.
      await IsarDatabase.deleteEncryptionKey();
      AppLogger.debug('AppResetService: Encryption key deleted from keystore.');

      // Wipe Hive Configurations
      await _hiveStore.clear();
      AppLogger.debug('AppResetService: Hive configuration wiped.');
    } catch (e, stack) {
      AppLogger.error('AppResetService: Failed to wipe data', e, stack);
      rethrow;
    }
  }
}
