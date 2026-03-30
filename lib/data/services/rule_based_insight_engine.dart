import 'dart:math';
import 'package:flutter/material.dart';

import '../../core/utils/app_logger.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/constants/category_constants.dart';
import '../../core/extensions/datetime_extensions.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/insight.dart';
import '../../domain/services/insight_engine.dart';
import '../../core/utils/uuid_generator.dart';

class RuleBasedInsightEngine implements InsightEngine {
  static int get _rentId => _idFor('Housing & Rent') ?? _idFor('Rent') ?? 3;
  static int get _subsId => _idFor('Subscriptions') ?? 5;
  static int get _foodId => _idFor('Food & Dining') ?? _idFor('Food') ?? 1;
  static int get _transportId => _idFor('Transport') ?? 2;
  static int get _shoppingId => _idFor('Shopping') ?? 6;
  static int get _healthId => _idFor('Health') ?? 7;

  static int? _idFor(String name) => CategoryConstants.seedCategories
      .where((c) => c.name.toLowerCase() == name.toLowerCase())
      .map((c) => c.id)
      .firstOrNull;

  static String _catName(int id) =>
      CategoryConstants.seedCategories
          .where((c) => c.id == id)
          .firstOrNull
          ?.name ??
      'Other';

  @override
  Future<List<Insight>> generate(
    List<Transaction> transactions,
    List<Budget> budgets,
    double? monthlyIncome,
  ) async {
    try {
      // Only consider debit transactions for most rules
      final debits = transactions
          .where((t) => t.source != TransactionSource.csvImport)
          .toList();
      final credits = transactions
          .where((t) =>
              t.bankName != null &&
              t.effectiveAmount > 0 &&
              t.merchantName.toLowerCase().contains('credit') == false)
          .toList();

      final now = DateTime.now();
      final firstOfMonth = DateTime(now.year, now.month, 1);
      final firstOfLastMonth = DateTime(now.year, now.month - 1, 1);
      final endOfLastMonth = firstOfMonth.subtract(const Duration(days: 1));

      final thisMonth =
          debits.where((t) => t.dateTime.isAfter(firstOfMonth)).toList();
      final lastMonth = debits
          .where((t) =>
              t.dateTime.isAfter(firstOfLastMonth) &&
              t.dateTime.isBefore(firstOfMonth))
          .toList();

      final List<Insight?> raw = [
        // Cashflow
        if (monthlyIncome != null && monthlyIncome > 0)
          _ruleCashflow(thisMonth, monthlyIncome),
        if (monthlyIncome != null && monthlyIncome > 0)
          _ruleSavingsRate(thisMonth, monthlyIncome),

        // Velocity
        _ruleVelocityAlert(thisMonth, lastMonth),
        _ruleSpendingFrequency(debits),

        // Patterns
        _ruleWeekendVsWeekday(thisMonth),
        _ruleLateNightSpend(thisMonth),
        _ruleMorningSpend(thisMonth),

        // Anomalies
        _ruleUnusualTransaction(debits),
        _ruleDuplicateCharge(thisMonth),
        _ruleMonthOverMonth(thisMonth, lastMonth),
        _ruleCategorySpike(debits),

        // Commitments
        _ruleSubscriptionTotal(debits),
        _ruleCommitmentLoad(thisMonth, monthlyIncome),
        _ruleBudgetBreach(thisMonth, budgets),
        _ruleBudgetAlert(thisMonth, budgets),
        if (monthlyIncome != null && monthlyIncome > 0)
          _ruleBalanceRunway(thisMonth, monthlyIncome),

        // Behaviour
        _ruleMerchantLoyalty(thisMonth),
        _ruleTopMerchant(thisMonth),
        _ruleAtmWithdrawal(debits),
        _ruleP2pTransfer(thisMonth),
        _ruleInternationalSpend(thisMonth),
        _ruleFixedVsVariable(thisMonth),
        _ruleNoSpendStreak(debits),
      ];

      final valid = raw.whereType<Insight>().toList();

      // Deduplicate by type
      final Map<InsightType, Insight> deduped = {};
      for (final ins in valid) {
        final existing = deduped[ins.type];
        if (existing == null ||
            _severityPriority(ins.severity) <
                _severityPriority(existing.severity)) {
          deduped[ins.type] = ins;
        }
      }

      final results = deduped.values.toList();

      // Sort by severity: Warning > Neutral > Positive
      results.sort((a, b) {
        final sp = _severityPriority(a.severity)
            .compareTo(_severityPriority(b.severity));
        if (sp != 0) return sp;
        return a.type.index.compareTo(b.type.index);
      });
      if (monthlyIncome == null || monthlyIncome == 0) {
        raw.add(Insight(
          id: UuidGenerator.generate(),
          type: InsightType.cashflow, // reuse closest type
          title: 'Set your income to unlock 6 more insights',
          body:
              'Income-based insights (savings rate, commitment load, balance runway) '
              'are waiting. Tap here to set your monthly income in Settings.',
          severity: InsightSeverity.neutral,
          generatedAt: DateTime.now(),
        ));
      }

      if (budgets.isEmpty && thisMonth.isNotEmpty) {
        final topCategory = _topCategoryName(thisMonth);
        raw.add(Insight(
          id: UuidGenerator.generate(),
          type: InsightType.budgetAlert,
          title: 'Set a budget to get spending alerts',
          body: topCategory != null
              ? 'You\'ve been spending on $topCategory. Set a monthly limit to get notified before you overspend.'
              : 'Set a monthly budget for any category to get overspending alerts.',
          severity: InsightSeverity.neutral,
          generatedAt: DateTime.now(),
        ));
      }
      return results.take(12).toList();
    } catch (e, stack) {
      AppLogger.error('InsightEngine.generate failed', e, stack);
      return [];
    }
  }

  String? _topCategoryName(List<Transaction> txns) {
    if (txns.isEmpty) return null;
    final byCategory = <int, double>{};
    for (final t in txns) {
      byCategory[t.categoryId] =
          (byCategory[t.categoryId] ?? 0) + t.effectiveAmount;
    }
    final topId =
        byCategory.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    return _catName(topId);
  }

  int _severityPriority(InsightSeverity s) {
    switch (s) {
      case InsightSeverity.warning:
        return 0;
      case InsightSeverity.neutral:
        return 1;
      case InsightSeverity.positive:
        return 2;
    }
  }

  // CASHFLOW
  Insight? _ruleCashflow(List<Transaction> thisMonth, double income) {
    if (thisMonth.isEmpty) return null;
    final spent = thisMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final net = income - spent;
    final pct = (spent / income * 100).round();

    if (pct >= 100) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.cashflow,
        title: 'Spent more than income',
        body: 'You have spent ${CurrencyFormatter.formatAmountShort(spent)} '
            'this month — ${pct - 100}% over your ₹${CurrencyFormatter.formatAmountShort(income)} income. '
            'Review discretionary spending.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: spent,
        compareValue: income,
      );
    }
    if (pct >= 80) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.cashflow,
        title: 'Spending close to income',
        body: 'You\'ve used $pct% of your monthly income already. '
            '${CurrencyFormatter.formatAmountShort(net)} remaining.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: spent,
        compareValue: income,
      );
    }
    return null;
  }

  /// Savings rate as a positive or warning insight.
  Insight? _ruleSavingsRate(List<Transaction> thisMonth, double income) {
    if (thisMonth.isEmpty) return null;
    final spent = thisMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final rate = ((income - spent) / income).clamp(-1.0, 1.0);
    final ratePct = (rate * 100).round();

    if (ratePct >= 30) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.savingsRate,
        title: 'Great savings this month',
        body: 'You\'re saving $ratePct% of your income — '
            '${CurrencyFormatter.formatAmountShort(income - spent)} saved so far. '
            'That\'s above the recommended 20%.',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: rate,
        metricLabel: '$ratePct%',
      );
    }
    if (ratePct > 0 && ratePct < 10) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.savingsRate,
        title: 'Low savings rate',
        body: 'You\'re saving only $ratePct% of your income this month. '
            'The recommended minimum is 20%.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: rate,
        metricLabel: '$ratePct%',
      );
    }
    return null;
  }

  // VELOCITY
  Insight? _ruleVelocityAlert(
      List<Transaction> thisMonth, List<Transaction> lastMonth) {
    if (thisMonth.isEmpty || lastMonth.isEmpty) return null;
    final now = DateTime.now();
    final dayOfMonth = now.day;
    if (dayOfMonth < 7) return null; // need at least a week of data

    final thisMonthSpend =
        thisMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final lastMonthSpend =
        lastMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);

    final daysInLastMonth = DateUtils.getDaysInMonth(
        now.month == 1 ? now.year - 1 : now.year,
        now.month == 1 ? 12 : now.month - 1);
    final dailyThis = thisMonthSpend / dayOfMonth;
    final dailyLast = lastMonthSpend / daysInLastMonth;

    if (dailyLast == 0) return null;
    final ratio = dailyThis / dailyLast;

    if (ratio >= 2.0) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.velocityAlert,
        title: 'Spending ${ratio.toStringAsFixed(1)}× faster',
        body:
            'Your daily average spend is ${CurrencyFormatter.formatAmountShort(dailyThis)} '
            'vs ${CurrencyFormatter.formatAmountShort(dailyLast)} last month. '
            'At this rate you\'ll spend ${CurrencyFormatter.formatAmountShort(dailyThis * daysInLastMonth)} this month.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: ratio,
        compareValue: dailyLast,
      );
    }
    if (ratio <= 0.5) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.velocityAlert,
        title: 'Spending much less this month',
        body:
            'Daily average is ${CurrencyFormatter.formatAmountShort(dailyThis)} — '
            'half of last month\'s ${CurrencyFormatter.formatAmountShort(dailyLast)}/day.',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: ratio,
      );
    }
    return null;
  }

  /// Transaction frequency — number of transactions per active day.
  Insight? _ruleSpendingFrequency(List<Transaction> txns) {
    if (txns.length < 10) return null;
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 30));
    final recent = txns.where((t) => t.dateTime.isAfter(cutoff)).toList();
    if (recent.isEmpty) return null;

    final activeDays = recent
        .map((t) => DateTime(t.dateTime.year, t.dateTime.month, t.dateTime.day))
        .toSet()
        .length;
    final avgPerDay = recent.length / (activeDays > 0 ? activeDays : 1);

    if (avgPerDay >= 5) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.velocityAlert,
        title: 'Very high transaction frequency',
        body: '${avgPerDay.toStringAsFixed(1)} transactions per active day. '
            'Frequent small purchases often add up unnoticed.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: avgPerDay,
      );
    }
    if (avgPerDay >= 3) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.velocityAlert,
        title: 'High spending frequency',
        body:
            'You make ${avgPerDay.toStringAsFixed(1)} transactions per day on average. '
            'Frequent small spends add up quickly.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
        metricValue: avgPerDay,
      );
    }
    return null;
  }

  //PATTERNS
  Insight? _ruleWeekendVsWeekday(List<Transaction> thisMonth) {
    if (thisMonth.isEmpty) return null;
    final now = DateTime.now();

    double weekendSpend = 0, weekdaySpend = 0;
    int weekendDays = 0, weekdayDays = 0;

    for (int i = 1; i <= now.day; i++) {
      final d = DateTime(now.year, now.month, i);
      if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
        weekendDays++;
      } else {
        weekdayDays++;
      }
    }
    for (final t in thisMonth) {
      if (t.dateTime.weekday == DateTime.saturday ||
          t.dateTime.weekday == DateTime.sunday) {
        weekendSpend += t.effectiveAmount;
      } else {
        weekdaySpend += t.effectiveAmount;
      }
    }

    if (weekdayDays == 0 || weekendDays == 0) return null;
    final avgWeekend = weekendSpend / weekendDays;
    final avgWeekday = weekdaySpend / weekdayDays;
    if (avgWeekday == 0) return null;

    final ratio = avgWeekend / avgWeekday;
    if (ratio >= 1.5) {
      final diffPct = ((ratio - 1) * 100).round();
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.weekendVsWeekday,
        title: 'Weekend spending $diffPct% higher',
        body:
            'You spend ${CurrencyFormatter.formatAmountShort(avgWeekend)}/day on weekends '
            'vs ${CurrencyFormatter.formatAmountShort(avgWeekday)}/day on weekdays this month.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: avgWeekend,
        compareValue: avgWeekday,
        metricLabel: '+$diffPct%',
      );
    }
    if (ratio <= 0.6) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.weekendVsWeekday,
        title: 'Lower weekend spending',
        body: 'You actually spend less on weekends — '
            '${CurrencyFormatter.formatAmountShort(avgWeekend)}/day vs '
            '${CurrencyFormatter.formatAmountShort(avgWeekday)}/day on weekdays.',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: avgWeekend,
        compareValue: avgWeekday,
      );
    }
    return null;
  }

  Insight? _ruleLateNightSpend(List<Transaction> thisMonth) {
    if (thisMonth.length < 5) return null;
    final lateNight = thisMonth
        .where((t) => t.dateTime.hour >= 22 || t.dateTime.hour < 4)
        .toList();
    if (lateNight.length < 3) return null;

    final total = lateNight.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final pct = (lateNight.length / thisMonth.length * 100).round();

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.lateNightSpend,
      title: 'Late-night spending pattern',
      body: '${lateNight.length} transactions after 10pm this month '
          '(${CurrencyFormatter.formatAmountShort(total)} total). '
          'That\'s $pct% of all your transactions.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: total,
      metricLabel: '${lateNight.length} txns',
    );
  }

  Insight? _ruleMorningSpend(List<Transaction> thisMonth) {
    if (thisMonth.length < 8) return null;
    final morning = thisMonth
        .where((t) => t.dateTime.hour >= 6 && t.dateTime.hour < 10)
        .toList();
    if (morning.length < 4) return null;

    final total = morning.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final avgPerTransaction = total / morning.length;

    // Only flag if morning spend is meaningful
    if (total < 500) return null;

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.morningSpend,
      title:
          'Morning routine costs ${CurrencyFormatter.formatAmountShort(total)}',
      body: '${morning.length} transactions between 6–10am this month. '
          'Average ${CurrencyFormatter.formatAmountShort(avgPerTransaction)} per morning purchase.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: total,
      metricLabel: CurrencyFormatter.formatAmountShort(total),
    );
  }

  // ANOMALIES
  Insight? _ruleUnusualTransaction(List<Transaction> txns) {
    if (txns.length < 10) return null;

    // Build median per merchant
    final byMerchant = <String, List<double>>{};
    for (final t in txns) {
      byMerchant.putIfAbsent(t.merchantName, () => []).add(t.effectiveAmount);
    }

    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    final recent = txns.where((t) => t.dateTime.isAfter(sevenDaysAgo)).toList();

    Insight? highest;
    double highestRatio = 2.5;

    for (final t in recent) {
      final history = byMerchant[t.merchantName];
      if (history == null || history.length < 3) continue;
      final sorted = List<double>.from(history)..sort();
      final median = sorted[sorted.length ~/ 2];
      if (median == 0) continue;
      final ratio = t.effectiveAmount / median;
      if (ratio > highestRatio) {
        highestRatio = ratio;
        highest = Insight(
          id: UuidGenerator.generate(),
          type: InsightType.unusualTransaction,
          title: 'Unusual ${t.merchantName} charge',
          body:
              '${CurrencyFormatter.formatAmount(t.effectiveAmount)} at ${t.merchantName} '
              'is ${ratio.toStringAsFixed(1)}× your typical '
              '${CurrencyFormatter.formatAmount(median)} there. '
              'Check if this was expected.',
          severity: InsightSeverity.warning,
          generatedAt: DateTime.now(),
          metricValue: t.effectiveAmount,
          compareValue: median,
        );
      }
    }
    return highest;
  }

  /// Same merchant + similar amount within 48 hours.
  Insight? _ruleDuplicateCharge(List<Transaction> thisMonth) {
    if (thisMonth.length < 4) return null;

    final sorted = List<Transaction>.from(thisMonth)
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    for (int i = 0; i < sorted.length - 1; i++) {
      final a = sorted[i];
      final b = sorted[i + 1];
      final hoursDiff = b.dateTime.difference(a.dateTime).inHours;
      if (hoursDiff > 48) continue;
      if (a.merchantName != b.merchantName) continue;
      // Amount within 5%
      final amtDiff = (a.effectiveAmount - b.effectiveAmount).abs();
      if (amtDiff / (a.effectiveAmount + 0.01) > 0.05) continue;
      if (a.effectiveAmount < 50) continue; // ignore tiny amounts

      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.duplicateCharge,
        title: 'Possible duplicate charge',
        body: '${a.merchantName} charged '
            '${CurrencyFormatter.formatAmount(a.effectiveAmount)} twice '
            'within ${hoursDiff == 0 ? 'minutes' : '${hoursDiff}h'}. '
            'Review if both are valid.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: a.effectiveAmount,
      );
    }
    return null;
  }

  /// Category-level month-over-month comparison.
  Insight? _ruleMonthOverMonth(
      List<Transaction> thisMonth, List<Transaction> lastMonth) {
    if (thisMonth.isEmpty || lastMonth.isEmpty) return null;
    final now = DateTime.now();
    if (now.day < 10) return null; // need enough of current month

    // Scale last month to current month progress
    final scaleFactor = DateUtils.getDaysInMonth(
            now.month == 1 ? now.year - 1 : now.year,
            now.month == 1 ? 12 : now.month - 1) /
        now.day;

    // Find the category with the biggest increase
    final thisSpend = <int, double>{};
    final lastSpend = <int, double>{};

    for (final t in thisMonth) {
      thisSpend[t.categoryId] =
          (thisSpend[t.categoryId] ?? 0) + t.effectiveAmount;
    }
    for (final t in lastMonth) {
      lastSpend[t.categoryId] =
          (lastSpend[t.categoryId] ?? 0) + t.effectiveAmount;
    }

    String? worstCat;
    double worstRatio = 1.3; // only flag if >30% increase

    for (final cat in thisSpend.keys) {
      final last = (lastSpend[cat] ?? 0) / scaleFactor;
      if (last < 200) continue; // ignore tiny baseline
      final ratio = thisSpend[cat]! / (last + 0.01);
      if (ratio > worstRatio) {
        worstRatio = ratio;
        worstCat = _catName(cat);
      }
    }

    if (worstCat != null) {
      final pct = ((worstRatio - 1) * 100).round();
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.monthOverMonth,
        title: '$worstCat up $pct% vs last month',
        body: 'At current pace, your $worstCat spend this month will be '
            '${pct}% higher than last month. Consider reviewing.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: worstRatio,
        metricLabel: '+$pct%',
      );
    }

    String? bestCat;
    double bestRatio = 0.7;
    for (final cat in thisSpend.keys) {
      final last = (lastSpend[cat] ?? 0) / scaleFactor;
      if (last < 500) continue;
      final ratio = thisSpend[cat]! / (last + 0.01);
      if (ratio < bestRatio) {
        bestRatio = ratio;
        bestCat = _catName(cat);
      }
    }
    if (bestCat != null) {
      final pct = ((1 - bestRatio) * 100).round();
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.monthOverMonth,
        title: '$bestCat spend down $pct%',
        body:
            'Your $bestCat spending is tracking $pct% lower than last month. Keep it up!',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: bestRatio,
        metricLabel: '-$pct%',
      );
    }
    return null;
  }

  /// Category spike: current week vs prior week.
  Insight? _ruleCategorySpike(List<Transaction> txns) {
    final now = DateTime.now();
    final startOfCurrentWeek = now.startOfWeek;
    final startOfPriorWeek =
        startOfCurrentWeek.subtract(const Duration(days: 7));

    final currWeek = <int, double>{};
    final priorWeek = <int, double>{};

    for (final t in txns) {
      if (!t.dateTime.isBefore(startOfCurrentWeek)) {
        currWeek[t.categoryId] =
            (currWeek[t.categoryId] ?? 0) + t.effectiveAmount;
      } else if (!t.dateTime.isBefore(startOfPriorWeek) &&
          t.dateTime.isBefore(startOfCurrentWeek)) {
        priorWeek[t.categoryId] =
            (priorWeek[t.categoryId] ?? 0) + t.effectiveAmount;
      }
    }

    String? spikedCat;
    double highestRatio = 1.5;

    for (final entry in currWeek.entries) {
      final prior = priorWeek[entry.key] ?? 0;
      if (prior < 100) continue;
      final ratio = entry.value / prior;
      if (ratio > highestRatio) {
        highestRatio = ratio;
        spikedCat = _catName(entry.key);
      }
    }

    if (spikedCat != null) {
      final pct = ((highestRatio - 1) * 100).round();
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.categorySpike,
        title: '$spikedCat up $pct% this week',
        body:
            'Your $spikedCat spending this week is $pct% higher than last week.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: highestRatio,
        metricLabel: '+$pct%',
      );
    }
    return null;
  }

  // COMMITMENTS
  Insight? _ruleSubscriptionTotal(List<Transaction> txns) {
    final cutoff = DateTime.now().subtract(const Duration(days: 35));
    final subTxns = txns
        .where((t) => t.categoryId == _subsId && t.dateTime.isAfter(cutoff))
        .toList();

    subTxns.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final deduped = <String, Transaction>{};
    for (final t in subTxns) {
      if (!deduped.containsKey(t.merchantName)) deduped[t.merchantName] = t;
    }

    if (deduped.length < 2) return null;
    final total =
        deduped.values.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final names = deduped.keys.take(3).join(', ');

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.subscriptionTotal,
      title:
          '${deduped.length} subscriptions totalling ${CurrencyFormatter.formatAmountShort(total)}/mo',
      body:
          'Active: $names${deduped.length > 3 ? ' and ${deduped.length - 3} more' : ''}. '
          'That\'s ${CurrencyFormatter.formatAmount(total * 12)} per year.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      relatedCategoryId: _subsId,
      metricValue: total,
      metricLabel: CurrencyFormatter.formatAmountShort(total),
    );
  }

  /// EMI + insurance + loan payments as % of income.
  Insight? _ruleCommitmentLoad(List<Transaction> thisMonth, double? income) {
    if (income == null || income == 0) return null;

    // Fixed commitment keywords
    final commitmentKeywords = [
      'emi',
      'loan',
      'insurance',
      'premium',
      'sip',
      'mutual fund',
      'standing instruction',
      'mandate',
      'mortgage',
      'credit card bill',
    ];

    final commitmentSpend = thisMonth.where((t) {
      final lower = t.merchantName.toLowerCase();
      return commitmentKeywords.any((k) => lower.contains(k)) ||
          t.categoryId == _rentId ||
          t.categoryId == _subsId;
    }).fold<double>(0, (s, t) => s + t.effectiveAmount);

    final pct = (commitmentSpend / income * 100).round();

    if (pct >= 60) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.commitmentLoad,
        title: '$pct% of income locked in commitments',
        body:
            '${CurrencyFormatter.formatAmountShort(commitmentSpend)} goes to fixed obligations '
            '(EMIs, insurance, rent, subscriptions) — leaving only '
            '${CurrencyFormatter.formatAmountShort(income - commitmentSpend)} flexible.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: commitmentSpend / income,
        metricLabel: '$pct%',
      );
    }
    return null;
  }

  /// Budget breach: already over the limit.
  Insight? _ruleBudgetBreach(
      List<Transaction> thisMonth, List<Budget> budgets) {
    if (budgets.isEmpty) return null;

    Budget? worstBudget;
    double worstOverrun = 0;

    for (final budget in budgets) {
      if (budget.limitAmount <= 0) continue;
      final spent = thisMonth
          .where((t) => t.categoryId == budget.categoryId)
          .fold<double>(0, (s, t) => s + t.effectiveAmount);
      if (spent >= budget.limitAmount) {
        final overrun = spent - budget.limitAmount;
        if (overrun > worstOverrun) {
          worstOverrun = overrun;
          worstBudget = budget;
        }
      }
    }

    if (worstBudget != null) {
      final catName = _catName(worstBudget.categoryId);
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.budgetBreach,
        title: '$catName budget exceeded',
        body:
            'You\'ve gone ${CurrencyFormatter.formatAmountShort(worstOverrun)} over '
            'your ${CurrencyFormatter.formatAmountShort(worstBudget.limitAmount)} $catName budget.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        relatedCategoryId: worstBudget.categoryId,
        metricValue: worstOverrun,
      );
    }
    return null;
  }

  /// Budget alert: approaching (≥80%) but not yet exceeded.
  Insight? _ruleBudgetAlert(List<Transaction> thisMonth, List<Budget> budgets) {
    if (budgets.isEmpty) return null;

    for (final budget in budgets) {
      if (budget.limitAmount <= 0) continue;
      final spent = thisMonth
          .where((t) => t.categoryId == budget.categoryId)
          .fold<double>(0, (s, t) => s + t.effectiveAmount);
      final pct = spent / budget.limitAmount;
      if (pct >= 0.80 && pct < 1.0) {
        final catName = _catName(budget.categoryId);
        final remaining = budget.limitAmount - spent;
        return Insight(
          id: UuidGenerator.generate(),
          type: InsightType.budgetAlert,
          title: '$catName budget ${(pct * 100).round()}% used',
          body: 'Only ${CurrencyFormatter.formatAmountShort(remaining)} left '
              'in your $catName budget for this month.',
          severity: InsightSeverity.warning,
          generatedAt: DateTime.now(),
          relatedCategoryId: budget.categoryId,
          metricValue: pct,
          metricLabel: '${(pct * 100).round()}%',
        );
      }
    }
    return null;
  }

  /// Balance runway: how many days until the account runs dry.
  Insight? _ruleBalanceRunway(List<Transaction> thisMonth, double income) {
    if (thisMonth.isEmpty) return null;
    final now = DateTime.now();
    final dayOfMonth = now.day;
    if (dayOfMonth < 5) return null;

    final spent = thisMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);
    final dailyBurn = spent / dayOfMonth;
    if (dailyBurn == 0) return null;

    final remaining = income - spent;
    if (remaining <= 0) return null;
    final daysLeft = (remaining / dailyBurn).round();

    if (daysLeft <= 10) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.balanceRunway,
        title: 'Only ~$daysLeft days of budget left',
        body:
            'At ${CurrencyFormatter.formatAmountShort(dailyBurn)}/day average, '
            'you\'ll exhaust this month\'s income in ~$daysLeft days.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        metricValue: daysLeft.toDouble(),
        metricLabel: '$daysLeft days',
      );
    }
    return null;
  }

  // BEHAVIOUR
  Insight? _ruleMerchantLoyalty(List<Transaction> thisMonth) {
    if (thisMonth.length < 6) return null;

    // Check food category specifically (most relevant for loyalty)
    final foodTxns = thisMonth.where((t) => t.categoryId == _foodId).toList();
    if (foodTxns.length < 4) return null;

    final byMerchant = <String, double>{};
    for (final t in foodTxns) {
      byMerchant[t.merchantName] =
          (byMerchant[t.merchantName] ?? 0) + t.effectiveAmount;
    }

    final totalFood = byMerchant.values.fold(0.0, (s, v) => s + v);
    if (totalFood == 0) return null;

    final top = byMerchant.entries.reduce((a, b) => a.value > b.value ? a : b);
    final loyalty = top.value / totalFood;

    if (loyalty >= 0.6) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.merchantLoyalty,
        title: '${(loyalty * 100).round()}% of food spend at ${top.key}',
        body: '${CurrencyFormatter.formatAmountShort(top.value)} out of your '
            '${CurrencyFormatter.formatAmountShort(totalFood)} food spend goes to '
            '${top.key} alone. Try alternatives to diversify.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
        relatedCategoryId: _foodId,
        metricValue: loyalty,
        metricLabel: '${(loyalty * 100).round()}%',
      );
    }
    return null;
  }

  /// Top merchant by total spend this month.
  Insight? _ruleTopMerchant(List<Transaction> thisMonth) {
    if (thisMonth.isEmpty) return null;
    final byMerchant = <String, double>{};
    double total = 0;
    for (final t in thisMonth) {
      byMerchant[t.merchantName] =
          (byMerchant[t.merchantName] ?? 0) + t.effectiveAmount;
      total += t.effectiveAmount;
    }
    if (total == 0) return null;

    final top = byMerchant.entries.reduce((a, b) => a.value > b.value ? a : b);
    final pct = (top.value / total * 100).round();

    if (pct < 15) return null; // only flag if dominant

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.topMerchant,
      title: '${top.key} is your top spend',
      body: '${CurrencyFormatter.formatAmountShort(top.value)} at ${top.key} '
          'this month — $pct% of all your spending.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: top.value,
      metricLabel: CurrencyFormatter.formatAmountShort(top.value),
    );
  }

  /// ATM withdrawals — signals cash-heavy spending (untraceable).
  Insight? _ruleAtmWithdrawal(List<Transaction> txns) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 30));
    final atm = txns
        .where((t) =>
            t.dateTime.isAfter(cutoff) &&
            (t.merchantName.toLowerCase().contains('atm') ||
                t.merchantName == 'ATM Withdrawal'))
        .toList();

    if (atm.length < 2) return null;
    final total = atm.fold<double>(0, (s, t) => s + t.effectiveAmount);

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.atmWithdrawal,
      title:
          '${atm.length} ATM withdrawals (${CurrencyFormatter.formatAmountShort(total)})',
      body: 'Cash withdrawals don\'t leave a spending trail. '
          'Consider using UPI or cards for better tracking.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: total,
      metricLabel: CurrencyFormatter.formatAmountShort(total),
    );
  }

  /// P2P transfer detection.
  Insight? _ruleP2pTransfer(List<Transaction> thisMonth) {
    final p2p = thisMonth
        .where((t) =>
            t.merchantName == 'UPI Transfer' ||
            t.merchantName.toLowerCase().contains('transfer to'))
        .toList();

    if (p2p.isEmpty) return null;
    final total = p2p.fold<double>(0, (s, t) => s + t.effectiveAmount);

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.p2pTransfer,
      title:
          '${p2p.length} personal transfers (${CurrencyFormatter.formatAmountShort(total)})',
      body:
          'You\'ve sent ${CurrencyFormatter.formatAmountShort(total)} via UPI to personal contacts. '
          'Tag these as splits or reimbursements if needed.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: total,
    );
  }

  /// International / foreign currency spend detection.
  Insight? _ruleInternationalSpend(List<Transaction> thisMonth) {
    // Detect by merchant name patterns or note field
    final intl = thisMonth.where((t) {
      final m = t.merchantName.toLowerCase();
      final n = (t.note ?? '').toLowerCase();
      return m.contains('international') ||
          m.contains('foreign') ||
          n.contains('usd') ||
          n.contains('eur') ||
          n.contains('gbp') ||
          n.contains('aed');
    }).toList();

    if (intl.isEmpty) return null;
    final total = intl.fold<double>(0, (s, t) => s + t.effectiveAmount);

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.internationalSpend,
      title:
          '${intl.length} international transaction${intl.length > 1 ? 's' : ''}',
      body:
          '${CurrencyFormatter.formatAmountShort(total)} in foreign currency charges detected. '
          'Remember to check for forex markup fees.',
      severity: InsightSeverity.neutral,
      generatedAt: DateTime.now(),
      metricValue: total,
    );
  }

  /// Fixed vs variable spend ratio.
  Insight? _ruleFixedVsVariable(List<Transaction> thisMonth) {
    if (thisMonth.length < 5) return null;
    final total = thisMonth.fold<double>(0, (s, t) => s + t.effectiveAmount);
    if (total == 0) return null;

    final fixedSpend = thisMonth
        .where((t) => t.categoryId == _rentId || t.categoryId == _subsId)
        .fold<double>(0, (s, t) => s + t.effectiveAmount);

    final ratio = fixedSpend / total;

    if (ratio > 0.65) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.commitmentLoad,
        title: '${(ratio * 100).round()}% fixed costs',
        body: '${CurrencyFormatter.formatAmountShort(fixedSpend)} of your '
            '${CurrencyFormatter.formatAmountShort(total)} monthly spend is fixed obligations.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
        metricValue: ratio,
        metricLabel: '${(ratio * 100).round()}%',
      );
    }
    if (ratio < 0.2 && total > 15000) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.commitmentLoad,
        title: 'Mostly variable spending',
        body:
            'Over 80% of your spend is variable — flexible areas where savings are possible.',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: ratio,
      );
    }
    return null;
  }

  /// Positive: days without any discretionary spend.
  Insight? _ruleNoSpendStreak(List<Transaction> txns) {
    if (txns.isEmpty) return null;
    final now = DateTime.now();

    // Find the longest streak of days with no discretionary spend in last 30 days
    final discretionaryCats = {_foodId, _shoppingId, _transportId};
    final recentDiscretionary = txns
        .where((t) =>
            t.dateTime.isAfter(now.subtract(const Duration(days: 30))) &&
            discretionaryCats.contains(t.categoryId))
        .toList();

    if (recentDiscretionary.isEmpty) return null;

    final spendDays = recentDiscretionary
        .map((t) => DateTime(t.dateTime.year, t.dateTime.month, t.dateTime.day))
        .toSet();

    int currentStreak = 0;
    int maxStreak = 0;
    for (int i = 1; i <= 30; i++) {
      final day =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      if (!spendDays.contains(day)) {
        currentStreak++;
        maxStreak = max(maxStreak, currentStreak);
      } else {
        currentStreak = 0;
      }
    }

    if (maxStreak >= 3) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.noSpendStreak,
        title: '$maxStreak-day no-spend streak',
        body:
            'You went $maxStreak days without any food, shopping, or travel spend. '
            'That\'s excellent financial discipline.',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
        metricValue: maxStreak.toDouble(),
        metricLabel: '$maxStreak days',
      );
    }
    return null;
  }
}
