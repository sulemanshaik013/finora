import '../../core/utils/app_logger.dart';
import '../../core/utils/uuid_generator.dart';
import '../../core/constants/category_constants.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/repositories/category_repository.dart';

enum SmsTransactionType { debit, credit, refund, unknown }

enum SmsPaymentMode {
  upi,
  card,
  neft,
  imps,
  rtgs,
  atm,
  wallet,
  netbanking,
  fastag,
  unknown
}

class SmsParseResult {
  final bool isFinancial;
  final String? rejectReason;

  // Financial fields
  final double? amount;
  final String? merchantNormalized;
  final String? merchantRaw;
  final String? category;
  final DateTime? txnDate;
  final SmsTransactionType txnType;
  final SmsPaymentMode paymentMode;
  final String? accountMasked;
  final double? availableBalance;
  final String? upiRef;
  final String? bankName;
  final double confidence; // 0.0–1.0

  const SmsParseResult._({
    required this.isFinancial,
    this.rejectReason,
    this.amount,
    this.merchantNormalized,
    this.merchantRaw,
    this.category,
    this.txnDate,
    this.txnType = SmsTransactionType.unknown,
    this.paymentMode = SmsPaymentMode.unknown,
    this.accountMasked,
    this.availableBalance,
    this.upiRef,
    this.bankName,
    this.confidence = 0.0,
  });

  factory SmsParseResult.nonFinancial(String reason) =>
      SmsParseResult._(isFinancial: false, rejectReason: reason);
}

class OnDeviceIntelligence {
  final CategoryRepository _categoryRepo;
  final TransactionRepository _txnRepo;

  // In-memory caches loaded from Isar on init
  final Map<String, String> _merchantOverrides = {}; // raw_key → canonical
  final Map<String, bool?> _senderOverrides = {}; // sender  → force/skip

  bool _initialized = false;

  OnDeviceIntelligence({
    required CategoryRepository categoryRepo,
    required TransactionRepository txnRepo,
  })  : _categoryRepo = categoryRepo,
        _txnRepo = txnRepo;

  Future<void> initialize() async {
    if (_initialized) return;
    await _loadMerchantOverrides();
    _initialized = true;
    AppLogger.debug('OnDeviceIntelligence: initialized');
  }

  Future<void> _loadMerchantOverrides() async {
    try {
      final overrides = await _categoryRepo.getAllOverrides();
      _merchantOverrides.addAll(
          overrides.map((k, v) => MapEntry(k.toLowerCase(), v.toString())));
    } catch (e) {
      AppLogger.debug(
          'OnDeviceIntelligence: could not load merchant overrides');
    }
  }

  SmsParseResult parse(String sms, {String? sender}) {
    final lower = sms.toLowerCase();

    // Sender override
    final senderRule = _senderOverrides[sender];
    if (senderRule == false) {
      return SmsParseResult.nonFinancial('sender_blacklisted');
    }

    // OTP guard
    if (_isOtp(lower)) return SmsParseResult.nonFinancial('otp');

    // Non-transaction financial noise
    if (_isNoise(lower)) return SmsParseResult.nonFinancial('noise');

    // Scoring (replaces TFLite CNN)
    final score = _score(lower, sms);
    final threshold = senderRule == true ? 2 : 3;
    if (score < threshold)
      return SmsParseResult.nonFinancial('low_score($score)');

    // Amount extraction
    final amount = _extractAmount(sms);
    if (amount == null) return SmsParseResult.nonFinancial('no_amount');

    // Extract all fields
    final txnType = _extractTxnType(lower);
    final mode = _extractMode(lower);
    final date = _extractDate(sms);
    final account = _extractAccount(sms);
    final balance = _extractBalance(sms);
    final upiRef = _extractUpiRef(sms);
    final bank = _extractBank(lower);
    final rawMerchant = _extractMerchantRaw(sms);
    final normMerchant = rawMerchant != null
        ? _normalizeMerchant(rawMerchant)
        : _fallbackMerchant(lower);
    final category = _classifyCategory(sms, normMerchant);

    // Composite confidence
    final fieldsFilled = [
      amount != null,
      normMerchant != null,
      date != null,
      mode != SmsPaymentMode.unknown,
      txnType != SmsTransactionType.unknown,
    ].where((b) => b).length;
    final confidence =
        ((score / 10.0) * 0.6 + fieldsFilled * 0.08).clamp(0.0, 1.0);

    return SmsParseResult._(
      isFinancial: true,
      amount: amount,
      merchantNormalized: normMerchant ?? 'Unknown',
      merchantRaw: rawMerchant,
      category: category,
      txnDate: date,
      txnType: txnType,
      paymentMode: mode,
      accountMasked: account,
      availableBalance: balance,
      upiRef: upiRef,
      bankName: bank,
      confidence: confidence,
    );
  }

  void learnMerchant(String rawMerchant, String canonicalName) {
    final key = rawMerchant.toLowerCase().trim();
    _merchantOverrides[key] = canonicalName;
    _categoryRepo.saveOverride(key, _categoryIdForName(canonicalName) ?? 8);
    AppLogger.debug(
        'OnDeviceIntelligence: learned merchant $rawMerchant → $canonicalName');
  }

  /// Blacklist a sender (all future SMS from them are skipped).
  void blacklistSender(String sender) => _senderOverrides[sender] = false;

  /// Whitelist a sender (lower threshold, always parsed).
  void whitelistSender(String sender) => _senderOverrides[sender] = true;

  bool _isOtp(String lower) {
    if (lower.contains('otp') ||
        lower.contains('one time password') ||
        lower.contains('verification code') ||
        lower.contains('do not share') ||
        lower.contains('never ask') ||
        lower.contains('bank never') ||
        lower.contains('is secret') ||
        lower.contains('is your otp') ||
        lower.contains('enter the code')) return true;
    if (RegExp(r'valid\s+for\s+\d+\s*min').hasMatch(lower)) return true;
    if (RegExp(r'^\d{4,8}\s+is\s+(?:your|the|an)?\s*(?:otp|one.?time|code|pin)')
        .hasMatch(lower)) return true;
    if (RegExp(r'(?:use|enter|share)\s+\d{4,8}\s+(?:as|to|for)')
        .hasMatch(lower)) return true;
    return false;
  }

  bool _isNoise(String lower) {
    // Hard verbs: never noise
    final hasHardVerb = _hardVerbs.any((v) => lower.contains(v));
    if (hasHardVerb) return false;

    if (_promoKeywords.any((k) => lower.contains(k))) return true;
    if (lower.contains('has been activated') ||
        lower.contains('welcome to') ||
        lower.contains('kyc')) return true;
    if (lower.contains('fastag') &&
        (lower.contains('balance') || lower.contains('recharg')) &&
        !lower.contains('debited')) return true;
    if (lower.contains('fund bal') &&
        lower.contains('securities bal') &&
        lower.contains('excludes')) return true;
    return false;
  }

  static const _hardVerbs = [
    'debited',
    'credited',
    'spent on',
    'withdrawn',
    'paid at',
    'payment successful',
    'payment processed',
    'successfully processed',
    'txn of',
    'transaction of',
  ];

  static const _promoKeywords = [
    'congratulations',
    'you have won',
    'you won',
    'limited time offer',
    'click here',
    'apply now',
    'pre-approved loan',
    'special offer',
    'shop now',
    'hurry',
    'explore now',
    '% off',
  ];

  static final List<(int, RegExp)> _scoreRules = [
    // Hard verbs → 3 pts each
    (
      3,
      RegExp(
          r'\b(?:debited|credited|spent\s+on|withdrawn|paid\s+at|txn\s+of|transaction\s+of|neft|imps|rtgs)\b',
          caseSensitive: false)
    ),
    // Completion keywords → 2 pts
    (
      2,
      RegExp(
          r'\b(?:payment\s+successful|payment\s+processed|successfully\s+processed|payment\s+received|payment\s+of|amount\s+of)\b',
          caseSensitive: false)
    ),
    // Refund confirmed → 2 pts
    (
      2,
      RegExp(r'\brefund\b.*\b(?:processed|initiated|credited)\b',
          caseSensitive: false)
    ),
    // Wallet payment → 2 pts
    (
      2,
      RegExp(
          r'\busing\s+(?:amazon\s+pay|paytm|phonepe|google\s+pay|gpay).*\b(?:balance|wallet|upi)\b',
          caseSensitive: false)
    ),
    // Standing instruction confirmed → 2 pts
    (
      2,
      RegExp(r'\bstanding\s+instruction\b.*\b(?:processed|executed|success)\b',
          caseSensitive: false)
    ),
    // Amount present → 2 pts
    (
      2,
      RegExp(r'(?:INR|Rs\.?)\s*[\d,]+(?:\.\d{1,2})?|₹\s*[\d,]+',
          caseSensitive: false)
    ),
    // Account/card reference → 1 pt
    (
      1,
      RegExp(r'\b(?:a/c|acct|account|card)\s*[x*\d]{2,}', caseSensitive: false)
    ),
    // Bank name → 1 pt
    (
      1,
      RegExp(
          r'\b(?:icici|hdfc|sbi|axis|kotak|yes\s+bank|pnb|idfc|indusind|federal|canara|union\s+bank)\b',
          caseSensitive: false)
    ),
    // Payment mode → 1 pt
    (
      1,
      RegExp(r'\b(?:upi|atm|netbanking|credit\s+card|debit\s+card)\b',
          caseSensitive: false)
    ),
    // Available balance → 1 pt
    (1, RegExp(r'\bavl\.?\s*(?:bal|limit|lmt)\b', caseSensitive: false)),
  ];

  int _score(String lower, String raw) {
    int score = 0;
    for (final (pts, pattern) in _scoreRules) {
      if (pattern.hasMatch(raw)) score += pts;
    }
    return score;
  }

  static final _amountPatterns = [
    RegExp(r'(?:INR|Rs\.?)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    RegExp(r'₹\s*([\d,]+(?:\.\d{1,2})?)'),
    RegExp(r'payment\s+of\s+(?:INR|Rs\.?)\s*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false),
    RegExp(r'txn\s+of\s+(?:INR|Rs\.?)\s*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false),
    RegExp(r'amount\s+of\s+(?:INR|Rs\.?)\s*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false),
    RegExp(r'(?:USD|GBP|EUR|AED)\s*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false),
  ];

  double? _extractAmount(String sms) {
    for (final p in _amountPatterns) {
      final m = p.firstMatch(sms);
      if (m != null) {
        final raw = m.group(1)?.replaceAll(',', '').trim();
        if (raw == null || raw.isEmpty) continue;
        final v = double.tryParse(raw);
        if (v != null && v >= 1.0) return v;
      }
    }
    return null;
  }

  SmsTransactionType _extractTxnType(String lower) {
    final isDebit = [
      'debited',
      'spent',
      'withdrawn',
      'paid at',
      'paid via',
      'payment of',
      'payment successful',
      'standing instruction',
      'mandate'
    ].any((k) => lower.contains(k));
    final isCredit =
        ['credited', 'received', 'refund'].any((k) => lower.contains(k));

    if (isDebit && isCredit) {
      return SmsTransactionType.debit;
    }
    if (lower.contains('refund')) return SmsTransactionType.refund;
    if (isDebit) return SmsTransactionType.debit;
    if (isCredit) return SmsTransactionType.credit;
    return SmsTransactionType.debit;
  }

  static final _modePat = <MapEntry<SmsPaymentMode, RegExp>>[
    MapEntry(
        SmsPaymentMode.upi,
        RegExp(
            r'\bUPI\b|@(?:oksbi|okhdfcbank|okaxis|ybl|axisbank|icici|paytm|apl|upi)\b',
            caseSensitive: false)),
    MapEntry(
        SmsPaymentMode.card,
        RegExp(
            r'\b(?:credit\s+card|debit\s+card|card\s+[Xx\d]{4,}|card\s+xx)\b',
            caseSensitive: false)),
    MapEntry(SmsPaymentMode.atm, RegExp(r'\bATM\b', caseSensitive: false)),
    MapEntry(SmsPaymentMode.neft, RegExp(r'\bNEFT\b', caseSensitive: false)),
    MapEntry(SmsPaymentMode.imps, RegExp(r'\bIMPS\b', caseSensitive: false)),
    MapEntry(SmsPaymentMode.rtgs, RegExp(r'\bRTGS\b', caseSensitive: false)),
    MapEntry(
        SmsPaymentMode.fastag, RegExp(r'\bFASTag\b', caseSensitive: false)),
    MapEntry(SmsPaymentMode.netbanking,
        RegExp(r'\bNet\s*Banking\b', caseSensitive: false)),
    MapEntry(
        SmsPaymentMode.wallet,
        RegExp(r'\b(?:Paytm|PhonePe|GPay|Amazon\s*Pay|wallet)\b',
            caseSensitive: false)),
  ];

  SmsPaymentMode _extractMode(String lower) {
    for (final e in _modePat) {
      if (e.value.hasMatch(lower)) return e.key;
    }
    return SmsPaymentMode.unknown;
  }

  static final _monthMap = {
    'jan': '01',
    'feb': '02',
    'mar': '03',
    'apr': '04',
    'may': '05',
    'jun': '06',
    'jul': '07',
    'aug': '08',
    'sep': '09',
    'oct': '10',
    'nov': '11',
    'dec': '12',
  };

  DateTime? _extractDate(String sms) {
    // "03-Dec-22" or "08-Jul-23"
    final p1 = RegExp(
        r'\b(\d{1,2})[-/](Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[-/](\d{2,4})\b',
        caseSensitive: false);
    var m = p1.firstMatch(sms);
    if (m != null) {
      final day = m.group(1)!.padLeft(2, '0');
      final mon = _monthMap[m.group(2)!.toLowerCase()] ?? '01';
      var yr = m.group(3)!;
      if (yr.length == 2) yr = '20$yr';
      return DateTime.tryParse('$yr-$mon-$day');
    }
    // "2024-01-15"
    final p2 = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
    m = p2.firstMatch(sms);
    if (m != null)
      return DateTime.tryParse('${m.group(1)}-${m.group(2)}-${m.group(3)}');
    // "15/01/2024"
    final p3 = RegExp(r'\b(\d{2})[-/](\d{2})[-/](\d{4})\b');
    m = p3.firstMatch(sms);
    if (m != null)
      return DateTime.tryParse('${m.group(3)}-${m.group(2)}-${m.group(1)}');
    return null;
  }

  String? _extractAccount(String sms) {
    final p = RegExp(
        r'(?:Acct|Account|A/c)\s*(?:No\.?)?\s*([Xx\*]{0,4}\d{2,6})'
        r'|Card\s+([Xx\*]{2}\d{4})'
        r'|[Xx]{2}(\d{4})'
        r'|\*{2,}(\d{4,5})',
        caseSensitive: false);
    final m = p.firstMatch(sms);
    return m?.group(1) ?? m?.group(2) ?? m?.group(3) ?? m?.group(4);
  }

  double? _extractBalance(String sms) {
    final p = RegExp(
        r'(?:Avl\.?\s*(?:Bal|Balance|Limit|Lmt)|balance\s+is)\s*[:.]?\s*(?:INR|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false);
    final m = p.firstMatch(sms);
    if (m == null) return null;
    return double.tryParse(m.group(1)!.replaceAll(',', ''));
  }

  String? _extractUpiRef(String sms) {
    return RegExp(r'UPI\s*(?:Ref\.?\s*(?:no\.?)?\s*|:?\s*)(\d{9,15})',
            caseSensitive: false)
        .firstMatch(sms)
        ?.group(1);
  }

  String? _extractBank(String lower) {
    if (lower.contains('hdfc')) return 'HDFC Bank';
    if (lower.contains('icici')) return 'ICICI Bank';
    if (lower.contains('state bank') ||
        lower.contains('sbi') ||
        lower.contains('sbin') ||
        lower.contains('sbg') ||
        lower.contains('sbh')) return 'SBI';
    if (lower.contains('axis')) return 'Axis Bank';
    if (lower.contains('kotak')) return 'Kotak Bank';
    if (lower.contains('indusind')) return 'IndusInd Bank';
    if (lower.contains('yes bank')) return 'Yes Bank';
    if (lower.contains('federal')) return 'Federal Bank';
    if (lower.contains('idfc')) return 'IDFC Bank';
    if (lower.contains('pnb') || lower.contains('punjab national'))
      return 'PNB';
    if (lower.contains('canara')) return 'Canara Bank';
    if (lower.contains('union bank')) return 'Union Bank';
    if (lower.contains('amex') || lower.contains('american express'))
      return 'Amex';
    if (lower.contains('rbl')) return 'RBL Bank';
    return null;
  }

  static final _merchantPatterns = [
    // "Info: Swiggy." / "Info: EBA*MF-AXIS"
    RegExp(
        r'Info:\s*(?:VSI\*|BIL\*|CMS\*|EBA\*[A-Z\-]*|INFT\*|ONL\*)?([A-Za-z][A-Za-z0-9 \-\.]{2,30})',
        caseSensitive: false),
    // "at AMAZON." / "at TW Coffee HSR"
    RegExp(
        r'\bat\s+([A-Z][A-Z0-9 \.\*\-]{1,30}?)(?=\s*[\.,]|\s+on\b|\s+avl|\s+for\s+rs|\s+limit|\s*$)',
        caseSensitive: false),
    // "payment of Rs X for Google Play, as per Standing"
    RegExp(
        r'(?:payment\s+of\s+(?:Rs|INR|USD|GBP)[\s\d\.,]+for|for)\s+([A-Za-z][A-Za-z0-9 \-\.]{2,35})(?:,|\s+as\s+per\s+standing|\s+as\s+per\s+si)',
        caseSensitive: false),
    // "payment for Netflix on"
    RegExp(
        r'payment\s+(?:of\s+(?:Rs|INR)[\s\d\.,]+\s+)?for\s+([A-Za-z][A-Za-z0-9 \-\.]{2,35})(?:\s+on\b|\s*[\.,]|$)',
        caseSensitive: false),
  ];

  String? _extractMerchantRaw(String sms) {
    for (final p in _merchantPatterns) {
      final m = p.firstMatch(sms);
      if (m != null) {
        var raw = m.group(1)!.trim();
        // Remove trailing amounts
        raw = raw
            .replaceAll(
                RegExp(r'\s+(?:for\s+)?(?:Rs|INR)\.?\s*[\d,\.]+.*$',
                    caseSensitive: false),
                '')
            .trim();
        raw = raw.replaceAll(RegExp(r'[\.\*\-]+$'), '').trim();
        if (raw.isNotEmpty &&
            !raw.toLowerCase().contains('merchant pos') &&
            !RegExp(r'^[\d\s]+$').hasMatch(raw)) {
          return raw;
        }
      }
    }
    return null;
  }

  String? _fallbackMerchant(String lower) {
    for (final wallet in [
      'amazon pay',
      'paytm',
      'phonepe',
      'google pay',
      'gpay'
    ]) {
      if (lower.contains(wallet) &&
          (lower.contains('balance') || lower.contains('wallet'))) {
        return wallet
            .split(' ')
            .map((w) => w[0].toUpperCase() + w.substring(1))
            .join(' ');
      }
    }
    if (lower.contains('upi') && lower.contains('@')) return 'UPI Transfer';
    if (lower.contains('atm') && lower.contains('withdrawn')) {
      return 'ATM Withdrawal';
    }
    if (lower.contains('amazon.in')) return 'Amazon';
    return null;
  }

  static const Map<String, String> _builtinMerchants = {
    // E-commerce
    'amazon': 'Amazon', 'amzn': 'Amazon', 'amazon.in': 'Amazon',
    'ind*amazon': 'Amazon', 'amazonrecha': 'Amazon',
    'flipkart': 'Flipkart', 'myntra': 'Myntra', 'ajio': 'AJIO',
    'meesho': 'Meesho', 'nykaa': 'Nykaa', 'snapdeal': 'Snapdeal',
    // Food
    'swiggy': 'Swiggy', 'swiggy food': 'Swiggy', 'swiggy limi': 'Swiggy',
    'zomato': 'Zomato', 'payu zomato': 'Zomato',
    'dominos': "Domino's", 'domino': "Domino's",
    'mcdonalds': "McDonald's", 'mcd': "McDonald's",
    'kfc': 'KFC', 'subway': 'Subway', 'pizza hut': 'Pizza Hut',
    'burger king': 'Burger King', 'starbucks': 'Starbucks',
    // Groceries
    'bigbasket': 'BigBasket', 'bb daily': 'BigBasket Daily',
    'blinkit': 'Blinkit', 'grofers': 'Blinkit', 'grofers ind': 'Blinkit',
    'zepto': 'Zepto', 'jiomart': 'JioMart', 'dunzo': 'Dunzo',
    'licious': 'Licious', 'dmart': 'D-Mart', 'spar': 'SPAR',
    'dailydel': 'Daily Delivery', 'dailydel soluti': 'Daily Delivery',
    // Travel
    'irctc': 'IRCTC', 'makemytrip': 'MakeMyTrip', 'mmt': 'MakeMyTrip',
    'redbus': 'redBus', 'indigo': 'IndiGo', 'interglobe': 'IndiGo',
    'ola': 'Ola', 'uber': 'Uber', 'rapido': 'Rapido',
    // Entertainment
    'netflix': 'Netflix', 'hotstar': 'Disney+ Hotstar',
    'amazon prime': 'Amazon Prime', 'spotify': 'Spotify',
    'youtube': 'YouTube', 'pvr': 'PVR Cinemas', 'inox': 'INOX',
    'bookmyshow': 'BookMyShow',
    // Utilities
    'airtel': 'Airtel', 'jio': 'Jio', 'vodafone': 'Vodafone', 'bsnl': 'BSNL',
    'tata play': 'Tata Play', 'bescom': 'BESCOM', 'msedcl': 'MSEDCL',
    // Payments
    'paytm': 'Paytm', 'phonepe': 'PhonePe', 'gpay': 'Google Pay',
    'google pay': 'Google Pay', 'google play': 'Google Play',
    'googleplay': 'Google Play', 'amazon pay': 'Amazon Pay',
    'cred': 'CRED', 'mobikwik': 'MobiKwik', 'freecharge': 'Freecharge',
    // Finance
    'zerodha': 'Zerodha', 'upstox': 'Upstox', 'groww': 'Groww',
    // Health
    'pharmeasy': 'PharmEasy', '1mg': '1mg', 'netmeds': 'Netmeds',
    'apollo': 'Apollo',
    // Retail
    'croma': 'Croma', 'lifestyle': 'Lifestyle',
    // Special
    'atm withdrawal': 'ATM Withdrawal', 'fastag': 'FASTag Toll',
  };

  static final _noisePrefix = RegExp(
      r'^(?:VSI\*|BIL\*|CMS\*|EBA\*|INFT\*|ONL\*|IND\*|PAYU\s+)',
      caseSensitive: false);

  String _normalizeMerchant(String raw) {
    var clean = raw.replaceFirst(_noisePrefix, '').trim();
    clean = clean.replaceAll(RegExp(r'[\.\*\-]+$'), '').trim();
    final key = clean.toLowerCase();

    // User-defined overrides
    if (_merchantOverrides.containsKey(key)) return _merchantOverrides[key]!;

    // Exact builtin match
    if (_builtinMerchants.containsKey(key)) return _builtinMerchants[key]!;

    // Prefix / substring match (longest first, min length 4)
    final sortedKeys = _builtinMerchants.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final k in sortedKeys) {
      if (k.length >= 4 && (key.startsWith(k) || key.contains(k))) {
        return _builtinMerchants[k]!;
      }
    }

    // Title case fallback
    return clean
        .split(' ')
        .map((w) =>
            w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  static final List<(String, RegExp)> _categoryRules = [
    (
      'Food & Dining',
      RegExp(
          r'\b(?:Swiggy|Zomato|Domino|McDonald|KFC|Subway|Pizza|Burger|restaurant|cafe|food|coffee)\b',
          caseSensitive: false)
    ),
    (
      'Transport',
      RegExp(
          r'\b(?:IRCTC|MakeMyTrip|RedBus|Ola|Uber|Rapido|IndiGo|FASTag|Toll|airport|flight|cab|metro|bus|petrol|fuel)\b',
          caseSensitive: false)
    ),
    (
      'Groceries',
      RegExp(
          r'\b(?:BigBasket|Zepto|Blinkit|Grofers|JioMart|D-?Mart|SPAR|Dunzo|Licious|Daily\s+Delivery)\b',
          caseSensitive: false)
    ),
    (
      'Shopping',
      RegExp(
          r'\b(?:Amazon|Flipkart|Myntra|AJIO|Meesho|Nykaa|Croma|Lifestyle)\b',
          caseSensitive: false)
    ),
    (
      'Utilities',
      RegExp(
          r'\b(?:BESCOM|electricity|water\s+bill|broadband|Airtel|Jio|Vodafone|BSNL|DTH|recharge|bill\s+pay)\b',
          caseSensitive: false)
    ),
    (
      'Entertainment',
      RegExp(
          r'\b(?:Netflix|Hotstar|Spotify|YouTube|Amazon\s+Prime|PVR|INOX|BookMyShow)\b',
          caseSensitive: false)
    ),
    (
      'Health',
      RegExp(
          r'\b(?:PharmEasy|1mg|Netmeds|hospital|medical|pharmacy|clinic|Apollo)\b',
          caseSensitive: false)
    ),
    (
      'Subscriptions',
      RegExp(
          r'\b(?:Netflix|Spotify|Hotstar|Amazon\s+Prime|YouTube|Apple|Google\s+One|iCloud|Office\s+365)\b',
          caseSensitive: false)
    ),
    (
      'Housing & Rent',
      RegExp(r'\b(?:rent|housing|maintenance|society|flat\s+no|pg|hostel)\b',
          caseSensitive: false)
    ),
  ];

  String? _classifyCategory(String sms, String? merchant) {
    final combined = '$sms ${merchant ?? ''}';
    for (final (cat, pat) in _categoryRules) {
      if (pat.hasMatch(combined)) return cat;
    }
    return null;
  }

  int? _categoryIdForName(String name) => CategoryConstants.seedCategories
      .where((c) => c.name.toLowerCase() == name.toLowerCase())
      .map((c) => c.id)
      .firstOrNull;
}
