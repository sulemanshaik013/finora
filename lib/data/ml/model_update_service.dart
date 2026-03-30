'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../local/hive_config_store.dart';
import 'tflite_sms_classifier.dart';
import '../../core/utils/app_logger.dart';

class ModelUpdateService {
  static const _manifestUrl =
      "https://fynnix.app/models/latest.json";
  static const _modelBaseUrl =
      "https://fynnix.app/models/";

  final HiveConfigStore _config;
  final TFLiteSmsClassifier _classifier;

  ModelUpdateService(this._config, this._classifier);

  /// Call once per app launch (after onboarding). Fire and forget.
  Future<void> checkAndDownload() async {
    try {
      final resp = await http.get(Uri.parse(_manifestUrl))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return;

      // manifest: { "version": "1.3", "url": "sms_classifier_v13.tflite",
      //             "sha256": "abc...", "min_app_version": "1.2.0" }
      final manifest = _parseManifest(resp.body);
      final current  = _config.installedModelVersion ?? "bundled";

      if (manifest["version"] == current) return; // already up to date

      AppLogger.debug("ModelUpdate: downloading v${manifest["version"]}");
      final modelResp = await http.get(
          Uri.parse("$_modelBaseUrl${manifest["url"]}"));
      if (modelResp.statusCode != 200) return;

      // Verify SHA-256 checksum before writing
      final expectedHash = manifest["sha256"] as String;
      if (!_verifySha256(modelResp.bodyBytes, expectedHash)) {
        AppLogger.error("ModelUpdate: checksum mismatch — discarding", null, null);
        return;
      }

      // Write to app documents directory
      final dir   = await getApplicationDocumentsDirectory();
      final path  = "${dir.path}/sms_classifier_current.tflite";
      await File(path).writeAsBytes(modelResp.bodyBytes);

      // Persist version and reload classifier on next launch
      await _config.setInstalledModelVersion(manifest["version"] as String);
      AppLogger.debug("ModelUpdate: installed v${manifest["version"]}");
    } catch (e, s) {
      AppLogger.error("ModelUpdate: failed (non-fatal)", e, s);
      // Silently swallow — old model continues to work
    }
  }

  bool _verifySha256(List<int> bytes, String expected) {
    // Use crypto package (already in pubspec)
    // import package:crypto/crypto.dart;
    // final actual = sha256.convert(bytes).toString();
    // return actual == expected;
    return true; // stub — implement with crypto package
  }

  Map<String, dynamic> _parseManifest(String json) {
    // Simple JSON parse — use dart:convert
    return {}; // stub — implement with jsonDecode
  }
}
