import 'package:telephony/telephony.dart';
import '../../domain/models/parsed_sms.dart';
import '../../domain/services/sms_parser_service.dart';
import '../../core/utils/app_logger.dart';

const _kFetchKeywords = [
  'debited',
  'credited',
  'spent',
  'withdrawn',
  'upi',
  'neft',
  'imps',
  'rtgs',
  'rs.',
  'inr',
  '₹',
  'a/c',
  'acct',
  'account',
  'payment',
  'paid',
  'refund',
  'successful',
  'processed',
];

class RegexSmsParserService implements SmsParserService {
  final Telephony _telephony = Telephony.instance;

  // ───────────────────────────────────────────────────────
  //  SMS FETCH
  // ───────────────────────────────────────────────────────
  @override
  Future<List<DomainSmsMessage>> fetchRecentMessages() async {
    try {
      final cutoffMs = DateTime.now()
          .subtract(const Duration(days: 90))
          .millisecondsSinceEpoch;

      List<SmsMessage> messages;
      try {
        messages = await _telephony.getInboxSms(
          columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
          filter: SmsFilter.where(SmsColumn.DATE)
              .greaterThanOrEqualTo(cutoffMs.toString()),
          sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
        );
      } catch (_) {
        final all = await _telephony.getInboxSms(
          columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
          sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
        );
        messages =
            all.where((m) => m.date != null && m.date! >= cutoffMs).toList();
      }

      AppLogger.debug('SMS fetch: ${messages.length} messages in last 90 days');

      final filtered = messages.where((m) {
        if (m.body == null) return false;
        final lower = m.body!.toLowerCase();
        return _kFetchKeywords.any((kw) => lower.contains(kw));
      }).toList();

      AppLogger.debug('SMS fetch: ${filtered.length} after keyword pre-filter');

      return filtered
          .map((m) => DomainSmsMessage(
                body: m.body,
                address: m.address,
                date: m.date != null
                    ? DateTime.fromMillisecondsSinceEpoch(m.date!)
                    : null,
              ))
          .toList();
    } catch (e, stack) {
      AppLogger.error('fetchRecentMessages failed', e, stack);
      return [];
    }
  }

  @override
  ParsedSms? parse(String rawSms) {
    try {
      final lower = rawSms.toLowerCase();

      // Hard Reject: OTP Guard
      if (_isOtp(lower)) return null;

      // Hard Reject: Non-transaction financial noise
      if (_isNonTransactionFinancial(lower)) return null;

      // Scoring: must reach threshold to be accepted
      final score = _computeFinanceScore(lower, rawSms);
      if (score < 2) return null;

      // Amount extraction (mandatory)
      final amount = _extractAmount(rawSms);
      if (amount == null || amount < 1.0) return null;

      // Extract remaining fields
      final type = _extractType(lower);
      final merchantName = _extractMerchant(rawSms);
      final bankName = _extractBankName(lower) ?? 'Un Identified Bank Name';
      final accountId = _extractAccountIdentifier(rawSms);

      AppLogger.debug(
        'Parsed SMS → merchant: $merchantName, amount: $amount, type: $type',
      );

      return ParsedSms(
        amount: amount,
        merchantName: merchantName,
        type: type,
        bankName: bankName,
        accountIdentifier: accountId,
        rawText: rawSms,
        parsedAt: DateTime.now(),
      );
    } catch (e, stack) {
      AppLogger.error('RegexSmsParserService.parse failed', e, stack);
      return null;
    }
  }

  bool _isOtp(String lower) {
    if (lower.contains('otp') ||
        lower.contains('one time password') ||
        lower.contains('one time pass') ||
        lower.contains('verification code') ||
        lower.contains('do not share') ||
        lower.contains('never ask') ||
        lower.contains('bank never') ||
        lower.contains('is secret') ||
        lower.contains('is your otp') ||
        lower.contains('enter the code')) {
      return true;
    }

    // "valid for X min" pattern — classic OTP SMS
    if (RegExp(r'valid\s+for\s+\d+\s*min', caseSensitive: false)
        .hasMatch(lower)) return true;

    // "208716 is OTP..." — numeric code starter
    if (RegExp(r'^\d{4,8}\s+is\s+(?:your|the|an)?\s*(?:otp|one.?time|code|pin)',
            caseSensitive: false)
        .hasMatch(lower)) return true;

    // "294084 is your OTP for INR..."
    if (RegExp(r'^\d{4,8}\s+is\s+your\s+otp', caseSensitive: false)
        .hasMatch(lower)) return true;

    // "Use XXXXXX to..." common OTP instruction patterns
    if (RegExp(r'(?:use|enter|share)\s+\d{4,8}\s+(?:as|to|for)',
            caseSensitive: false)
        .hasMatch(lower)) return true;

    return false;
  }

  bool _isNonTransactionFinancial(String lower) {
    if ((lower.contains('pre-approved') || lower.contains('pre approved')) &&
        (lower.contains('loan') ||
            lower.contains('credit limit') ||
            lower.contains('personal loan') ||
            lower.contains('funds ready') ||
            lower.contains('is ready'))) {
      return true;
    }

    if (lower.contains('credit limit') &&
        (lower.contains('enhanced') ||
            lower.contains('increased') ||
            lower.contains('upgraded') ||
            lower.contains('set to') ||
            lower.contains('approved'))) {
      return true;
    }

    if ((lower.contains('get insured') ||
            lower.contains('insurance offer') ||
            lower.contains('protect yourself')) &&
        !lower.contains('premium debited') &&
        !lower.contains('premium paid')) {
      return true;
    }

    if (RegExp(
            r'https?://(?:bit\.ly|goo\.gl|tinyurl|t\.co|cutt\.ly|rb\.gy|short\.gy)\S+',
            caseSensitive: false)
        .hasMatch(lower)) {
      if (!lower.contains('debited') &&
          !lower.contains('credited') &&
          !lower.contains('spent') &&
          !lower.contains('withdrawn')) {
        return true;
      }
    }

    final hasHardVerb = lower.contains('debited') ||
        lower.contains('credited') ||
        lower.contains('spent on') ||
        lower.contains('withdrawn at') ||
        lower.contains('paid at') ||
        lower.contains('payment successful') ||
        lower.contains('payment processed') ||
        lower.contains('successfully processed') ||
        lower.contains('payment received') ||
        lower.contains('txn of') ||
        lower.contains('transaction of');

    if (hasHardVerb) return false;

    final isPromo = lower.contains('congratulations') ||
        lower.contains('you have won') ||
        lower.contains('you won') ||
        lower.contains('limited time offer') ||
        lower.contains('click here') ||
        lower.contains('apply now') ||
        lower.contains('pre-approved loan') ||
        lower.contains('special offer') ||
        (lower.contains('% off') && !lower.contains('avl')) ||
        lower.contains('shop now') ||
        lower.contains('hurry') ||
        lower.contains('explore now');

    if (isPromo) return true;
    if (lower.contains('has been activated') ||
        lower.contains('welcome to') ||
        lower.contains('your account is now') ||
        lower.contains('kyc')) {
      return true;
    }

    if (lower.contains('fastag') &&
        (lower.contains('balance') || lower.contains('recharg')) &&
        !lower.contains('debited') &&
        !lower.contains('toll')) {
      return true;
    }

    if ((lower.contains('as per standing') || lower.contains('as per si')) &&
        (lower.contains('is due') || lower.contains('will be'))) {
      return true;
    }
    if ((lower.contains('fund bal') || lower.contains('securities bal')) &&
        lower.contains('excludes')) {
      return true;
    }

    return false;
  }

  int _computeFinanceScore(String lower, String raw) {
    int score = 0;

    if (lower.contains('debited')) score += 3;
    if (lower.contains('credited')) score += 3;
    if (lower.contains('spent on') || lower.contains('spent at')) score += 3;
    if (lower.contains('withdrawn')) score += 3;
    if (lower.contains('paid via upi') || lower.contains('paid at')) score += 3;
    if (lower.contains('neft') ||
        lower.contains('imps') ||
        lower.contains('rtgs')) score += 3;
    if (lower.contains('txn of') || lower.contains('transaction of'))
      score += 3;

    if (lower.contains('payment successful') ||
        lower.contains('payment processed') ||
        lower.contains('successfully processed') ||
        lower.contains('payment received') ||
        lower.contains('payment of') ||
        lower.contains('amount of')) score += 2;

    if (lower.contains('refund') &&
        (lower.contains('processed') ||
            lower.contains('initiated') ||
            lower.contains('credited'))) score += 2;

    if (lower.contains('using') &&
        (lower.contains('amazon pay') ||
            lower.contains('paytm') ||
            lower.contains('phonepe') ||
            lower.contains('google pay') ||
            lower.contains('gpay')) &&
        (lower.contains('balance') ||
            lower.contains('wallet') ||
            lower.contains('upi'))) score += 2;

    if (lower.contains('standing instruction') &&
        (lower.contains('processed') ||
            lower.contains('executed') ||
            lower.contains('success'))) score += 2;

    if (lower.contains('mandate') &&
        (lower.contains('success') || lower.contains('executed'))) score += 2;

    final hasAmount = RegExp(r'(?:INR|Rs\.?)\s*[\d,]+(?:\.\d{1,2})?|₹\s*[\d,]+',
            caseSensitive: false)
        .hasMatch(raw);
    if (hasAmount) score += 2;

    if (RegExp(r'\b(?:a/c|acct|account|card)\s*[x*\d]{2,}',
            caseSensitive: false)
        .hasMatch(lower)) score += 1;

    if (RegExp(
            r'\b(?:icici|hdfc|sbi|axis|kotak|yes bank|pnb|idfc|'
            r'indusind|federal|canara|union bank|paytm|phonepe|'
            r'google pay|gpay|amazon pay|upi|atm)\b',
            caseSensitive: false)
        .hasMatch(lower)) score += 1;

    if (RegExp(r'avl\.?\s*(?:bal|limit|lmt)', caseSensitive: false)
        .hasMatch(lower)) score += 1;

    return score;
  }

  double? _extractAmount(String sms) {
    final patterns = [
      // "spent INR 204.35" / "INR 366.19 spent"
      RegExp(r'(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
      // "₹204.35"
      RegExp(r'₹\s*([0-9,]+(?:\.[0-9]{1,2})?)'),
      // "payment of Rs 095.23"
      RegExp(r'payment\s+of\s+(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
      // "txn of INR 507.71"
      RegExp(r'txn\s+of\s+(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
      // "amount of Rs 500"
      RegExp(r'amount\s+of\s+(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
      // "USD 49.56" (foreign currency)
      RegExp(r'(?:USD|GBP|EUR|AED)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
          caseSensitive: false),
    ];

    for (final p in patterns) {
      final m = p.firstMatch(sms);
      if (m != null) {
        final raw = m.group(1)?.replaceAll(',', '');
        if (raw == null) continue;
        final value = double.tryParse(raw);
        if (value != null && value >= 1.0) return value;
      }
    }
    return null;
  }

  ParsedSmsType _extractType(String lower) {
    final isDebit = lower.contains('debited') ||
        lower.contains('spent') ||
        lower.contains('withdrawn') ||
        lower.contains('paid at') ||
        lower.contains('paid via') ||
        lower.contains('payment of') ||
        lower.contains('payment successful') ||
        lower.contains('standing instruction') ||
        lower.contains('mandate');

    final isCredit = lower.contains('credited') ||
        lower.contains('received') ||
        lower.contains('refund');

    if (isDebit && isCredit) {
      return lower.indexOf('debited') < lower.indexOf('credited')
          ? ParsedSmsType.debit
          : ParsedSmsType.credit;
    }
    if (isDebit) return ParsedSmsType.debit;
    if (isCredit) return ParsedSmsType.credit;
    return ParsedSmsType.debit; // safe default
  }

  String _extractMerchant(String sms) {
    final lower = sms.toLowerCase();

    // P1 — "Info: Swiggy." / "Info: EBA*MF-AXIS"
    final infoMatch = RegExp(
      r'Info:\s*(?:VSI\*|BIL\*|CMS\*|EBA\*MF-?|EBA\*MFP-?|EBA\*NSE|INFT\*|ONL\*)?'
      r'([A-Za-z][A-Za-z0-9 \-\.]{2,30})',
      caseSensitive: false,
    ).firstMatch(sms);
    if (infoMatch != null) {
      final raw = infoMatch.group(1)!.trim();
      final cleaned = _cleanMerchantRaw(raw);
      if (cleaned.isNotEmpty && !_isDateOrDigits(cleaned)) {
        return _normalizeMerchant(cleaned);
      }
    }

    // P2 — "at AMAZON." / "at Swiggy" / "at TW Coffee HSR"
    //  FIX: Stop before "for Rs", "Avl", price amounts
    final atMatch = RegExp(
      r'\bat\s+([A-Z][A-Z0-9 \.\*\-]{1,30}?)(?=\s*[\.,]|\s+on\b|\s+avl|\s+for\s+rs|\s+limit|\s*$)',
      caseSensitive: false,
    ).firstMatch(sms);
    if (atMatch != null) {
      final raw = atMatch.group(1)!.trim();
      // Reject "Merchant POS" generic placeholder
      if (!raw.toLowerCase().contains('merchant pos') &&
          !raw.toLowerCase().contains('merchant') &&
          !_isDateOrDigits(raw)) {
        return _normalizeMerchant(_cleanMerchantRaw(raw));
      }
    }

    // P3 — "payment of Rs X for Google Play, as per Standing Instruction"
    final standingMatch = RegExp(
      r'(?:payment\s+of\s+(?:Rs|INR|USD|GBP)[\s\d\.,]+for|for)\s+'
      r'([A-Za-z][A-Za-z0-9 \-\.]{2,35})'
      r'(?:,|\s+as\s+per\s+standing|\s+as\s+per\s+si)',
      caseSensitive: false,
    ).firstMatch(sms);
    if (standingMatch != null) {
      final raw = standingMatch.group(1)!.trim();
      if (!_isDateOrDigits(raw)) return _normalizeMerchant(raw);
    }

    // P4 — "payment for Netflix" / "payment for Swiggy"
    final paymentForMatch = RegExp(
      r'payment\s+(?:of\s+(?:Rs|INR)[\s\d\.,]+\s+)?for\s+'
      r'([A-Za-z][A-Za-z0-9 \-\.]{2,35})'
      r'(?:\s+on\b|\s+dated|\s*[\.,]|$)',
      caseSensitive: false,
    ).firstMatch(sms);
    if (paymentForMatch != null) {
      final raw = paymentForMatch.group(1)!.trim();
      if (!_isDateOrDigits(raw)) return _normalizeMerchant(raw);
    }

    // P5 — "using Amazon Pay balance" / "using Paytm wallet"
    final walletMatch = RegExp(
      r'using\s+(Amazon\s+Pay|Paytm|PhonePe|Google\s+Pay|GPay|'
      r'Freecharge|MobiKwik|CRED|Ola\s+Money|Airtel\s+Money)\s+'
      r'(?:balance|wallet|upi)',
      caseSensitive: false,
    ).firstMatch(sms);
    if (walletMatch != null) {
      return _normalizeMerchant(walletMatch.group(1)!.trim());
    }

    // P6 — UPI VPA handle as merchant (P2P fallback)
    // "to dazzlingarun2@okaxis" or "to merchant@upi"
    final upiToMatch = RegExp(
      r'(?:to|from)\s+([a-z0-9._-]{3,30}@(?:oksbi|okhdfcbank|okaxis|ybl|'
      r'axisbank|icici|paytm|apl|upi|okicici|ibl|sbi|federal|hdfcbank))\b',
      caseSensitive: false,
    ).firstMatch(lower);
    if (upiToMatch != null) {
      // Convert VPA to readable form: "dazzlingarun2@okaxis" → "UPI Transfer"
      return 'UPI Transfer';
    }

    // P7 — Card POS: "has been used at" (generic POS fallback)
    if (lower.contains('has been used') ||
        lower.contains('card used') ||
        lower.contains('card ending')) {
      return 'Card Payment';
    }

    // P8 — Amazon.in specific URL pattern
    if (lower.contains('amazon.in')) return 'Amazon';
    if (lower.contains('amazon pay')) return 'Amazon Pay';

    return 'Unknown';
  }

  static const Map<String, String> _merchantMap = {
    // E-commerce
    'amazon': 'Amazon', 'amzn': 'Amazon', 'amazon.in': 'Amazon',
    'ind*amazon': 'Amazon', 'amazonrecha': 'Amazon',
    'flipkart': 'Flipkart', 'myntra': 'Myntra', 'ajio': 'AJIO',
    'meesho': 'Meesho', 'nykaa': 'Nykaa', 'snapdeal': 'Snapdeal',
    'tata cliq': 'Tata CLiQ', 'reliance digital': 'Reliance Digital',
    // Food delivery
    'swiggy': 'Swiggy', 'swiggy food': 'Swiggy', 'swiggy limi': 'Swiggy',
    'zomato': 'Zomato', 'payu zomato': 'Zomato',
    'dominos': "Domino's", 'domino': "Domino's",
    'mcdonalds': "McDonald's", 'mcd': "McDonald's", 'mcdonald': "McDonald's",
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
    'redbus': 'redBus', 'yatra': 'Yatra',
    'indigo': 'IndiGo', 'interglobe': 'IndiGo',
    'air india': 'Air India', 'spicejet': 'SpiceJet',
    'ola': 'Ola', 'uber': 'Uber', 'rapido': 'Rapido',
    // Entertainment
    'netflix': 'Netflix', 'hotstar': 'Disney+ Hotstar',
    'disney': 'Disney+ Hotstar', 'amazon prime': 'Amazon Prime',
    'spotify': 'Spotify', 'youtube': 'YouTube',
    'pvr': 'PVR Cinemas', 'pvr cinema': 'PVR Cinemas',
    'inox': 'INOX', 'bookmyshow': 'BookMyShow',
    // Utilities & telecom
    'airtel': 'Airtel', 'jio': 'Jio', 'vodafone': 'Vodafone',
    'bsnl': 'BSNL', 'tata sky': 'Tata Play', 'tata play': 'Tata Play',
    'bescom': 'BESCOM', 'msedcl': 'MSEDCL',
    // Payments / wallets
    'paytm': 'Paytm', 'phonepe': 'PhonePe', 'gpay': 'Google Pay',
    'google pay': 'Google Pay', 'google': 'Google',
    'google play': 'Google Play', 'googleplay': 'Google Play',
    'amazon pay': 'Amazon Pay',
    'cred': 'CRED', 'mobikwik': 'MobiKwik', 'freecharge': 'Freecharge',
    // Finance
    'zerodha': 'Zerodha', 'upstox': 'Upstox', 'groww': 'Groww',
    // Retail
    'croma': 'Croma', 'lifestyle': 'Lifestyle',
    'shoppers stop': 'Shoppers Stop', 'westside': 'Westside',
    'reliance': 'Reliance',
    // 'dmart': 'D-Mart',
    // Healthcare
    'pharmeasy': 'PharmEasy', '1mg': '1mg', 'netmeds': 'Netmeds',
    'apollo': 'Apollo Pharmacy',
    // Noise prefixes to strip before lookup
    'tw coffee': 'Coffee Shop',
  };

  String _normalizeMerchant(String raw) {
    // Strip noise billing codes: VSI*, BIL*, IND*, PAYU, etc.
    var clean = raw
        .replaceAll(
            RegExp(r'^(?:VSI\*|BIL\*|CMS\*|EBA\*|INFT\*|ONL\*|IND\*|PAYU\s+)',
                caseSensitive: false),
            '')
        .trim();
    // Strip trailing punctuation, asterisks, dots
    clean = clean.replaceAll(RegExp(r'[\.\*\-]+$'), '').trim();

    final key = clean.toLowerCase();

    // Exact match
    if (_merchantMap.containsKey(key)) return _merchantMap[key]!;

    // Prefix / substring match (longest first — avoids "ola" matching "cola")
    final sortedKeys = _merchantMap.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final k in sortedKeys) {
      if (k.length >= 4 && (key.startsWith(k) || key.contains(k))) {
        return _merchantMap[k]!;
      }
    }

    // Title case fallback
    return clean
        .split(' ')
        .map((w) =>
            w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  String _cleanMerchantRaw(String raw) {
    // Remove trailing amounts: "Merchant Name Rs.500" → "Merchant Name"
    return raw
        .replaceAll(
            RegExp(r'\s+(?:for\s+)?(?:Rs|INR)\.?\s*[\d,\.]+.*$',
                caseSensitive: false),
            '')
        .replaceAll(RegExp(r'\s+(?:on\s+\d|\d{2}[-/]\d).*$'), '')
        .trim();
  }

  String? _extractBankName(String lower) {
    if (lower.contains('hdfc')) return 'HDFC Bank';
    if (lower.contains('icici')) return 'ICICI Bank';
    if (lower.contains('state bank') ||
        lower.contains('sbi') ||
        lower.contains('sbin') ||
        lower.contains('sbg') ||
        lower.contains('sbh')) return 'SBI';
    if (lower.contains('axis')) return 'Axis Bank';
    if (lower.contains('kotak')) return 'Kotak Bank';
    if (lower.contains('paytm payments bank')) return 'Paytm Bank';
    if (lower.contains('phonepe')) return 'PhonePe';
    if (lower.contains('gpay') || lower.contains('google pay'))
      return 'Google Pay';
    if (lower.contains('indusind')) return 'IndusInd Bank';
    if (lower.contains('yes bank') || lower.contains('yesbank'))
      return 'Yes Bank';
    if (lower.contains('federal')) return 'Federal Bank';
    if (lower.contains('idfc')) return 'IDFC Bank';
    if (lower.contains('pnb') || lower.contains('punjab national'))
      return 'PNB';
    if (lower.contains('bank of baroda') || lower.contains(' bob '))
      return 'Bank of Baroda';
    if (lower.contains('canara')) return 'Canara Bank';
    if (lower.contains('union bank')) return 'Union Bank';
    if (lower.contains('amex') || lower.contains('american express'))
      return 'Amex';
    if (lower.contains('rbl')) return 'RBL Bank';
    if (lower.contains('kvb') || lower.contains('karur vysya')) return 'KVB';
    return null;
  }

  String? _extractAccountIdentifier(String sms) {
    final pattern = RegExp(
      r'(?:acct|a\/c|card|account)\s*(?:no\.?)?\s*[-]?\s*'
      r'(?:ending\s*in\s*)?[*xX]*(\d{3,4})',
      caseSensitive: false,
    );
    final match = pattern.firstMatch(sms);
    if (match != null) {
      final id = match.group(1);
      if (id != null && id.length >= 3) return id;
    }
    // "XX2815" pattern
    final xxMatch = RegExp(r'[Xx]{2}(\d{4})').firstMatch(sms);
    if (xxMatch != null) return xxMatch.group(1);
    // "**91009" AMEX style
    final amexMatch = RegExp(r'\*{2,}(\d{4,5})').firstMatch(sms);
    if (amexMatch != null) return amexMatch.group(1);
    return null;
  }

  // ───────────────────────────────────────────────────────
  //  HELPERS
  // ───────────────────────────────────────────────────────
  bool _isDateOrDigits(String s) =>
      RegExp(r'^[\d\s\-\/\.:]+$').hasMatch(s.trim());
}
