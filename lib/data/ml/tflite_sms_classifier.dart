import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../../core/utils/app_logger.dart';

/// Output from the TFLite classifier.
class SmsClassification {
  final SmsClass primaryClass;   // financial | otp | promo | noise
  final double confidence;       // 0.0–1.0
  final int? categoryHint;       // Fynnix categoryId (1–8), null if non-financial
  final double categoryConfidence;
  final String modelVersion;

  const SmsClassification({
    required this.primaryClass,
    required this.confidence,
    this.categoryHint,
    required this.categoryConfidence,
    required this.modelVersion,
  });
  bool get isFinancial => primaryClass == SmsClass.financial
      && confidence >= TFLiteSmsClassifier.kFinancialThreshold;
}

enum SmsClass { financial, otp, promotional, noise }

class TFLiteSmsClassifier {
  static const kFinancialThreshold = 0.72; // tuned on val set
  static const kMaxTokens = 128;
  static const _modelAsset = "assets/models/sms_classifier.tflite";
  static const _vocabAsset = "assets/models/vocab.txt";

  Interpreter? _interpreter;
  Map<String, int> _vocab = {};
  String _modelVersion = "unknown";
  bool _initialized = false;

  static final TFLiteSmsClassifier _instance = TFLiteSmsClassifier._();
  factory TFLiteSmsClassifier() => _instance;
  TFLiteSmsClassifier._();

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      // Load model (tflite_flutter 0.10+ uses Dart FFI, no NDK required)
      _interpreter = await Interpreter.fromAsset(_modelAsset,
        options: InterpreterOptions()..threads = 2);

      // Load vocabulary for tokenization
      final raw = await rootBundle.loadString(_vocabAsset);
      int idx = 0;
      for (final line in raw.split("\n")) {
        final token = line.trim();
        if (token.isNotEmpty) _vocab[token] = idx++;
      }

      // Load model version from manifest
      final manifest = await rootBundle.loadString(
          "assets/models/model_version.json");
      _modelVersion = RegExp(r'"version":\s*"([^"]+)"')'
          .firstMatch(manifest)?.group(1) ?? "unknown";

      _initialized = true;
      AppLogger.debug("TFLite: initialized model v$_modelVersion");
    } catch (e, s) {
      AppLogger.error("TFLite: init failed", e, s);
      // App continues — falls back to regex pipeline
    }
  }

  /// Classify a single SMS. Returns null if model unavailable.
  SmsClassification? classify(String smsBody) {
    if (!_initialized || _interpreter == null) return null;
    try {
      final tokens = _tokenize(smsBody);
      // Output 0: class probabilities [4]
      // Output 1: category probabilities [8]
      final classOut = [List<double>.filled(4, 0)];
      final catOut   = [List<double>.filled(8, 0)];
      final inputs   = [tokens];
      final outputs  = {0: classOut, 1: catOut};
      _interpreter!.runForMultipleInputs(inputs, outputs);

      final classProbs = classOut[0];
      final catProbs   = catOut[0];

      final maxClassIdx = _argmax(classProbs);
      final maxCatIdx   = _argmax(catProbs);

      return SmsClassification(
        primaryClass:       SmsClass.values[maxClassIdx],
        confidence:         classProbs[maxClassIdx],
        categoryHint:       maxClassIdx == 0 ? maxCatIdx + 1 : null,
        categoryConfidence: catProbs[maxCatIdx],
        modelVersion:       _modelVersion,
      );
    } catch (e, s) {
      AppLogger.error("TFLite: inference failed", e, s);
      return null;
    }
  }

  // Subword tokenizer (simplified BPE-compatible)
  List<List<int>> _tokenize(String text) {
    final lower = text.toLowerCase();
    final tokens = List<int>.filled(kMaxTokens, 0); // 0 = [PAD]
    final words = lower.split(RegExp(r"\W+")).take(kMaxTokens);
    int i = 0;
    for (final word in words) {
      tokens[i++] = _vocab[word] ?? _vocab["[UNK]"] ?? 1;
    }
    return [tokens];
  }

  int _argmax(List<double> probs) {
    int best = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    return best;
  }

  void dispose() => _interpreter?.close();
}
