import 'package:telephony/telephony.dart';
import '../../domain/models/parsed_sms.dart';
import '../../domain/services/sms_parser_service.dart';
import '../../core/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────
//  LAYER 0 – Pre-fetch keyword filter (keeps only messages
//            that *might* be financial before we even parse)
// ─────────────────────────────────────────────────────────
const _kFetchKeywords = [
  'debited', 'credited', 'spent', 'withdrawn', 'upi',
  'neft', 'imps', 'rtgs', 'rs.', 'inr', 'a/c', 'acct',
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
          .subtract(const Duration(days: 30))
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
        messages = all.where((m) => m.date != null && m.date! >= cutoffMs).toList();
      }

      AppLogger.debug('SMS fetch: ${messages.length} messages in last 30 days');

      final filtered = messages.where((m) {
        if (m.body == null) return false;
        // Layer 0: Only keep messages that contain a financial keyword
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

  // ───────────────────────────────────────────────────────
  //  MAIN PARSE ENTRY POINT
  // ───────────────────────────────────────────────────────
  @override
  ParsedSms? parse(String rawSms) {
    try {
      final lower = rawSms.toLowerCase();

      // Layer 1 – Hard Reject: OTP Guard
      if (_isOtp(lower)) return null;

      // Layer 2 – Hard Reject: Non-transaction financial noise
      if (_isNonTransactionFinancial(lower)) return null;

      // Layer 3 – Hard Accept: Must contain a genuine transaction signal
      if (!_hasTransactionSignal(lower)) return null;

      // Layer 4 – Amount Extraction
      final amount = _extractAmount(rawSms);
      if (amount == null || amount < 1.0) return null; // Ignore sub-₹1 amounts

      // Detect transaction type
      final type = _extractType(lower);

      // Layer 5 – Entity Extraction
      final merchantName = _extractMerchant(rawSms);
      final bankName = _extractBankName(lower) ?? 'Unknown';
      final accountId = _extractAccountIdentifier(rawSms);

      AppLogger.debug(
          'Parsed SMS → merchant: $merchantName, amount: $amount, type: $type');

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

  // ───────────────────────────────────────────────────────
  //  LAYER 1 – OTP GUARD (very broad; errs on the side of caution)
  // ───────────────────────────────────────────────────────
  bool _isOtp(String lower) {
    // Direct OTP indicators
    if (lower.contains('otp') ||
        lower.contains('one time password') ||
        lower.contains('one time pass') ||
        lower.contains('verification code') ||
        lower.contains('do not share') ||
        lower.contains('never ask') ||
        lower.contains('bank never') ||
        lower.contains('is secret') ||
        lower.contains('is your otp') ||
        lower.contains('enter the code') ||
        lower.contains('valid for') && lower.contains('min')) {
      return true;
    }

    // Numeric-code starter patterns: "208716 is OTP..."
    if (RegExp(r'^\d{4,8}\s+is\s+(?:the\s+)?otp', caseSensitive: false)
        .hasMatch(lower)) {
      return true;
    }

    return false;
  }

  // ───────────────────────────────────────────────────────
  //  LAYER 2 – NON-TRANSACTION FINANCIAL NOISE
  // ───────────────────────────────────────────────────────
  bool _isNonTransactionFinancial(String lower) {
    // Bill / payment reminders (upcoming — not yet debited)
    if (lower.contains('is due by') ||
        lower.contains('due date') ||
        lower.contains('payment due') ||
        lower.contains('minimum due') ||
        lower.contains('min due') ||
        lower.contains('will be debited') ||
        lower.contains('standing instruction') ||
        lower.contains('auto-debit') ||
        lower.contains('auto debit')) {
      return true;
    }

    // Failed / reversed transactions
    if (lower.contains('unsuccessful') ||
        lower.contains('failed') ||
        lower.contains('declined') ||
        lower.contains('reversed') ||
        lower.contains('rejected') ||
        lower.contains('cancelled')) {
      return true;
    }

    // Portfolio / balance inquiry (NOT a transaction)
    if (lower.contains('fund bal') ||
        lower.contains('securities bal') ||
        lower.contains('portfolio') ||
        lower.contains('available balance is') ||
        lower.contains('your balance is now')) {
      return true;
    }

    // Gift cards / reward points
    if (lower.contains('gift card') ||
        lower.contains('reward') ||
        lower.contains('cashback') ||
        lower.contains('points earned') ||
        lower.contains('cash back')) {
      return true;
    }

    // Promotional / marketing signals
    if (lower.contains('pre-approved') ||
        lower.contains('pre approved') ||
        lower.contains('click here') ||
        lower.contains('apply now') ||
        lower.contains('get rs') ||
        lower.contains('win rs') ||
        lower.contains('win inr') ||
        lower.contains('offer') ||
        lower.contains('discount') ||
        lower.contains('congratulations') ||
        lower.contains('personal loan') ||
        lower.contains('credit limit increased') ||
        lower.contains('loan disburse') ||
        lower.contains('loan approved')) {
      return true;
    }

    // Logistics / delivery notifications
    if (lower.contains('delivery code') ||
        lower.contains('your order') ||
        lower.contains('out for delivery') ||
        lower.contains('arriving today') ||
        lower.contains('delivered') ||
        lower.contains('shipment') ||
        lower.contains('tracking number')) {
      return true;
    }

    // Account / service activations
    if (lower.contains('has been activated') ||
        lower.contains('welcome to') ||
        lower.contains('your account is now') ||
        lower.contains('kyc') ||
        lower.contains('fastag') && !lower.contains('fastag') && lower.contains('balance')) {
      return true;
    }

    // Subscription-only messages (upcoming, not completed)
    if ((lower.contains('as per standing') ||
            lower.contains('as per si')) &&
        (lower.contains('is due') || lower.contains('will be'))) {
      return true;
    }

    return false;
  }

  // ───────────────────────────────────────────────────────
  //  LAYER 3 – VALIDATED TRANSACTION SIGNAL
  // ───────────────────────────────────────────────────────
  bool _hasTransactionSignal(String lower) {
    return lower.contains('debited') ||
        lower.contains('credited') ||
        lower.contains('spent') ||
        lower.contains('withdrawn') ||
        lower.contains('paid via upi') ||
        lower.contains('transferred') ||
        lower.contains('neft') ||
        lower.contains('imps') ||
        lower.contains('rtgs');
  }

  // ───────────────────────────────────────────────────────
  //  LAYER 4 – AMOUNT EXTRACTION
  // ───────────────────────────────────────────────────────
  double? _extractAmount(String sms) {
    // Handles: INR 366.19, Rs. 42.97, Rs 0368.00, INR1,305.45, Rs0317
    final pattern = RegExp(
      r'(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    );
    final match = pattern.firstMatch(sms);
    if (match == null) return null;
    final raw = match.group(1)?.replaceAll(',', '');
    if (raw == null) return null;
    final value = double.tryParse(raw);
    // Filter out very small amounts (usually leftover balance artefacts)
    if (value == null || value < 1.0) return null;
    return value;
  }

  // ───────────────────────────────────────────────────────
  //  TRANSACTION TYPE
  // ───────────────────────────────────────────────────────
  ParsedSmsType _extractType(String lower) {
    // When both "debited" and "credited" appear, the USER's account is debited
    // and the merchant's account is credited → it's a DEBIT for the user
    if (lower.contains('debited') && lower.contains('credited')) {
      return lower.indexOf('debited') < lower.indexOf('credited')
          ? ParsedSmsType.debit
          : ParsedSmsType.credit;
    }
    if (lower.contains('debited') || lower.contains('spent') || lower.contains('withdrawn')) {
      return ParsedSmsType.debit;
    }
    if (lower.contains('credited') || lower.contains('received') || lower.contains('refund')) {
      return ParsedSmsType.credit;
    }
    return ParsedSmsType.debit;
  }

  // ───────────────────────────────────────────────────────
  //  LAYER 5 – MERCHANT EXTRACTION (priority-ordered)
  // ───────────────────────────────────────────────────────
  String _extractMerchant(String sms) {
    // P1 – "Info: Swiggy." or "Info:CRED." (most explicit, ICICI style)
    final infoRe = RegExp(
      r"Info\s*:\s*([A-Za-z0-9 \.\*\-&]+?)(?:\.|Available|Call|\n|$)",
      caseSensitive: false,
    );
    final infoM = infoRe.firstMatch(sms);
    if (infoM != null) {
      final raw = infoM.group(1)!.trim();
      // Reject UPI reference numbers e.g. "UPI-933716309044"
      if (!RegExp(r'^(?:UPI|IMPS|NEFT|REF)[-\s]\d+$', caseSensitive: false)
          .hasMatch(raw) && raw.isNotEmpty) {
        return _cleanMerchant(raw);
      }
    }

    // P2 – "at IND*Amazon.in." or "at CHAAYOS HSR LAY." (card transactions)
    final atRe = RegExp(
      r"\bat\s+([A-Za-z0-9 \*\.\-&\/]+?)(?:\s+on\s+\d|\.|Avl|Available|$)",
      caseSensitive: false,
    );
    final atM = atRe.firstMatch(sms);
    if (atM != null) {
      final raw = atM.group(1)!.trim();
      if (raw.isNotEmpty && !_isDateOrDigits(raw)) {
        return _cleanMerchant(raw);
      }
    }

    // P3 – UPI VPA smart extraction: "bharatpe098@yesbankltd" → "BharatPe"
    final vpaRe = RegExp(r'([a-zA-Z0-9\.\-_]+@[a-zA-Z]+)');
    final vpaM = vpaRe.firstMatch(sms);
    if (vpaM != null) {
      final vpa = vpaM.group(1)!;
      return _normalizeVpa(vpa);
    }

    // P4 – "&/and [MERCHANT NAME] credited"
    final andRe = RegExp(
      r"(?:&\s*|and\s+)([A-Za-z0-9 \.\-@]+?)\s+credited",
      caseSensitive: false,
    );
    final andM = andRe.firstMatch(sms);
    if (andM != null) {
      final raw = andM.group(1)!.trim();
      if (raw.isNotEmpty) return _cleanMerchant(raw);
    }

    // P5 – "to [MERCHANT]" (simple UPI transfers)
    final toRe = RegExp(
      r"\bto\s+([A-Za-z][A-Za-z0-9 \.\-]{2,40}?)(?:\s+on\s+\d|\.|Avl|$)",
      caseSensitive: false,
    );
    final toM = toRe.firstMatch(sms);
    if (toM != null) {
      final raw = toM.group(1)!.trim();
      if (raw.isNotEmpty && !_isDateOrDigits(raw)) return _cleanMerchant(raw);
    }

    return 'Unknown';
  }

  // ───────────────────────────────────────────────────────
  //  MERCHANT NAME CLEANING
  // ───────────────────────────────────────────────────────
  String _cleanMerchant(String raw) {
    String s = raw.trim();

    // Strip payment gateway prefixes
    final prefixes = ['IND*', 'RAZ*', 'RZP*', 'PG_', 'PAYU*', 'CC*'];
    for (final p in prefixes) {
      if (s.toUpperCase().startsWith(p)) {
        s = s.substring(p.length);
        break;
      }
    }

    // Strip trailing artifacts
    final suffixes = [' on', ' credited', '.in', '.com'];
    for (final suf in suffixes) {
      if (s.toLowerCase().endsWith(suf)) {
        s = s.substring(0, s.length - suf.length).trim();
      }
    }

    if (s.isEmpty) return 'Unknown';

    // Title-case
    return s
        .split(RegExp(r'[\s_]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + (w.length > 1 ? w.substring(1).toLowerCase() : ''))
        .join(' ');
  }

  // ───────────────────────────────────────────────────────
  //  VPA NORMALIZER: extracts human-readable names from UPI handles
  //  e.g. bharatpe09899148115@yesbankltd → BharatPe
  //       suprdaily.razorpay@hdfcbank    → SuprDaily
  //       googleplay@icici               → Google Play
  // ───────────────────────────────────────────────────────
  String _normalizeVpa(String vpa) {
    final prefix = vpa.split('@').first.toLowerCase();

    // Known VPA → merchant map
    const vpaMap = {
      'bharatpe': 'BharatPe',
      'googlepay': 'Google Pay',
      'googleplay': 'Google Play',
      'paytm': 'Paytm',
      'phonepe': 'PhonePe',
      'amazonpay': 'Amazon Pay',
      'amazon': 'Amazon',
      'swiggy': 'Swiggy',
      'zomato': 'Zomato',
      'uber': 'Uber',
      'ola': 'Ola',
      'netflix': 'Netflix',
      'spotify': 'Spotify',
      'hotstar': 'Disney+ Hotstar',
      'suprdaily': 'SuprDaily',
      'blinkit': 'Blinkit',
      'zepto': 'Zepto',
      'cred': 'CRED',
      'fastag': 'FASTag',
    };

    for (final entry in vpaMap.entries) {
      if (prefix.startsWith(entry.key)) return entry.value;
    }

    // Fallback: strip digits, title-case the prefix
    final cleaned = prefix.replaceAll(RegExp(r'\d+'), '').replaceAll(RegExp(r'[._\-]'), ' ').trim();
    if (cleaned.isEmpty) return vpa;
    return cleaned
        .split(' ')
        .where((w) => w.length > 1)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  // ───────────────────────────────────────────────────────
  //  BANK DETECTION
  // ───────────────────────────────────────────────────────
  String? _extractBankName(String lower) {
    if (lower.contains('hdfc')) return 'HDFC Bank';
    if (lower.contains('icici')) return 'ICICI Bank';
    if (lower.contains('state bank') || lower.contains('sbi') || lower.contains('sbin')) return 'SBI';
    if (lower.contains('axis')) return 'Axis Bank';
    if (lower.contains('kotak')) return 'Kotak Bank';
    if (lower.contains('paytm')) return 'Paytm Bank';
    if (lower.contains('phonepe')) return 'PhonePe';
    if (lower.contains('gpay') || lower.contains('google pay')) return 'Google Pay';
    if (lower.contains('indusind')) return 'IndusInd Bank';
    if (lower.contains('yes bank') || lower.contains('yesbank')) return 'Yes Bank';
    if (lower.contains('federal')) return 'Federal Bank';
    if (lower.contains('idfc')) return 'IDFC Bank';
    if (lower.contains('pnb') || lower.contains('punjab national')) return 'PNB';
    if (lower.contains('bank of baroda') || lower.contains('bob')) return 'Bank of Baroda';
    if (lower.contains('canara')) return 'Canara Bank';
    if (lower.contains('union bank')) return 'Union Bank';
    if (lower.contains('amex') || lower.contains('american express')) return 'Amex';
    if (lower.contains('kvb') || lower.contains('karur vysya')) return 'KVB';
    if (lower.contains('sbh') || lower.contains('sbg')) return 'SBH';
    return null;
  }

  // ───────────────────────────────────────────────────────
  //  ACCOUNT IDENTIFIER EXTRACTION
  // ───────────────────────────────────────────────────────
  String? _extractAccountIdentifier(String sms) {
    final pattern = RegExp(
      r'(?:acct|a\/c|card|account)\s*(?:no\.?)?\s*[-]?\s*(?:ending\s*in\s*)?[*xX]*(\d{3,4})',
      caseSensitive: false,
    );
    final match = pattern.firstMatch(sms);
    if (match != null) {
      final id = match.group(1);
      if (id != null && id.length >= 3) return id;
    }
    return null;
  }

  // ───────────────────────────────────────────────────────
  //  HELPERS
  // ───────────────────────────────────────────────────────
  bool _isDateOrDigits(String s) {
    // Returns true if the string is mostly numbers/dates (not a merchant name)
    return RegExp(r'^[\d\s\-\/\.:]+$').hasMatch(s.trim());
  }
}
