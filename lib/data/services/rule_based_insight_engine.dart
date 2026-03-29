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
  @override
  Future<List<Insight>> generate(
    List<Transaction> transactions,
    List<Budget> budgets,
    double? monthlyIncome,
  ) async {
    try {
      final List<Insight?> rawInsights = [
        _ruleCategorySpike(transactions),
        _ruleTopMerchant(transactions),
        _ruleSubscriptionTotal(transactions),
        _ruleWeekendVsWeekday(transactions),
        _ruleSpendingFrequency(transactions),
        _ruleFixedVsVariable(transactions),
        if (monthlyIncome != null && monthlyIncome > 0)
          _ruleSavingsRate(transactions, monthlyIncome),
        _ruleBudgetBreach(transactions, budgets),
        _ruleLateNightSpend(transactions),
      ];

      final validInsights = rawInsights.whereType<Insight>().toList();

      // Deduplicate by type
      final Map<InsightType, Insight> deduplicated = {};
      for (final insight in validInsights) {
        if (!deduplicated.containsKey(insight.type)) {
          deduplicated[insight.type] = insight;
        }
      }

      final results = deduplicated.values.toList();

      // Sort by severity: Warning > Neutral > Positive
      results.sort((a, b) {
        int priority(InsightSeverity s) {
          switch (s) {
            case InsightSeverity.warning:
              return 0;
            case InsightSeverity.neutral:
              return 1;
            case InsightSeverity.positive:
              return 2;
          }
        }

        return priority(a.severity).compareTo(priority(b.severity));
      });

      return results.take(7).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Insight Engine failed', e, stackTrace);
      return [];
    }
  }

  Insight? _ruleCategorySpike(List<Transaction> txns) {
    final now = DateTime.now();
    final startOfCurrentWeek = now.startOfWeek;
    final startOfPriorWeek =
        startOfCurrentWeek.subtract(const Duration(days: 7));

    final currentWeekSpend = <int, double>{};
    final priorWeekSpend = <int, double>{};

    for (final t in txns) {
      if (t.dateTime.isAfter(startOfCurrentWeek) ||
          t.dateTime.isAtSameMomentAs(startOfCurrentWeek)) {
        currentWeekSpend[t.categoryId] =
            (currentWeekSpend[t.categoryId] ?? 0) + t.effectiveAmount;
      } else if ((t.dateTime.isAfter(startOfPriorWeek) ||
              t.dateTime.isAtSameMomentAs(startOfPriorWeek)) &&
          t.dateTime.isBefore(startOfCurrentWeek)) {
        priorWeekSpend[t.categoryId] =
            (priorWeekSpend[t.categoryId] ?? 0) + t.effectiveAmount;
      }
    }

    int? maxSpikeCategoryId;
    double maxSpikePercentage = 0;

    for (final categoryId in currentWeekSpend.keys) {
      final current = currentWeekSpend[categoryId] ?? 0;
      final prior = priorWeekSpend[categoryId] ?? 0;

      if (prior > 0) {
        final spike = ((current - prior) / prior) * 100;
        if (spike > 25 && spike > maxSpikePercentage) {
          maxSpikePercentage = spike;
          maxSpikeCategoryId = categoryId;
        }
      } else if (current > 500) {
        // arbitrary threshold if no prior spend
        const spike = 100.0;
        if (spike > 25 && spike > maxSpikePercentage) {
          maxSpikePercentage = spike;
          maxSpikeCategoryId = categoryId;
        }
      }
    }

    if (maxSpikeCategoryId != null) {
      final categoryName = _getCategoryName(maxSpikeCategoryId);
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.categorySpike,
        title: 'Spending Spike',
        body:
            'Your $categoryName spend is up ${maxSpikePercentage.round()}% this week.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        relatedCategoryId: maxSpikeCategoryId,
      );
    }

    return null;
  }

  Insight? _ruleTopMerchant(List<Transaction> txns) {
    final now = DateTime.now();
    final currentMonthTxns = txns
        .where(
            (t) => t.dateTime.month == now.month && t.dateTime.year == now.year)
        .toList();

    if (currentMonthTxns.isEmpty) return null;

    final spendByMerchant = <String, double>{};
    double totalMonthSpend = 0;

    for (final t in currentMonthTxns) {
      spendByMerchant[t.merchantName] =
          (spendByMerchant[t.merchantName] ?? 0) + t.effectiveAmount;
      totalMonthSpend += t.effectiveAmount;
    }

    if (totalMonthSpend == 0) return null;

    String? topMerchant;
    double maxMerchantSpend = 0;

    for (final entry in spendByMerchant.entries) {
      if (entry.value > maxMerchantSpend) {
        maxMerchantSpend = entry.value;
        topMerchant = entry.key;
      }
    }

    if (topMerchant != null && (maxMerchantSpend / totalMonthSpend) > 0.15) {
      final formattedAmount =
          CurrencyFormatter.formatAmountShort(maxMerchantSpend);
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.topMerchant,
        title: 'Top Merchant',
        body:
            '$topMerchant is your top expense this month at $formattedAmount.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
      );
    }

    return null;
  }

  Insight? _ruleSubscriptionTotal(List<Transaction> txns) {
    final cutoffDate = DateTime.now().subtract(const Duration(days: 35));
    final subTxns = txns
        .where((t) => t.categoryId == 5 && t.dateTime.isAfter(cutoffDate))
        .toList();

    // Sort to keep newest first
    subTxns.sort((a, b) => b.dateTime.compareTo(a.dateTime));

    final deduplicated = <String, Transaction>{};
    for (final t in subTxns) {
      if (!deduplicated.containsKey(t.merchantName)) {
        deduplicated[t.merchantName] = t;
      }
    }

    if (deduplicated.length >= 2) {
      final totalSubsAmount = deduplicated.values
          .fold<double>(0, (sum, t) => sum + t.effectiveAmount);
      final formattedAmount =
          CurrencyFormatter.formatAmountShort(totalSubsAmount);
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.subscriptionTotal,
        title: 'Active Subscriptions',
        body:
            'You have ${deduplicated.length} active subscriptions totaling $formattedAmount/month.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
        relatedCategoryId: 5,
      );
    }

    return null;
  }

  Insight? _ruleWeekendVsWeekday(List<Transaction> txns) {
    final now = DateTime.now();
    final currentMonthTxns = txns
        .where(
            (t) => t.dateTime.month == now.month && t.dateTime.year == now.year)
        .toList();

    if (currentMonthTxns.isEmpty) return null;

    double weekendSpend = 0;
    double weekdaySpend = 0;

    for (final t in currentMonthTxns) {
      if (t.dateTime.weekday == DateTime.saturday ||
          t.dateTime.weekday == DateTime.sunday) {
        weekendSpend += t.effectiveAmount;
      } else {
        weekdaySpend += t.effectiveAmount;
      }
    }

    int weekendDaysPassed = 0;
    int weekdayDaysPassed = 0;

    for (int i = 1; i <= now.day; i++) {
      final d = DateTime(now.year, now.month, i);
      if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
        weekendDaysPassed++;
      } else {
        weekdayDaysPassed++;
      }
    }

    if (weekdayDaysPassed == 0 || weekendDaysPassed == 0) return null;

    final avgWeekend = weekendSpend / weekendDaysPassed;
    final avgWeekday = weekdaySpend / weekdayDaysPassed;

    if (avgWeekday > 0 && avgWeekend > avgWeekday * 1.4) {
      final diffPercent =
          (((avgWeekend - avgWeekday) / avgWeekday) * 100).round();
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.weekendVsWeekday,
        title: 'Weekend Splurge',
        body: 'You spend $diffPercent% more on weekends than weekdays.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
      );
    }

    return null;
  }

  Insight? _ruleSavingsRate(List<Transaction> txns, double income) {
    final now = DateTime.now();
    final currentMonthSpend = txns
        .where(
            (t) => t.dateTime.month == now.month && t.dateTime.year == now.year)
        .fold<double>(0, (sum, t) => sum + t.effectiveAmount);

    final savingsRate = ((income - currentMonthSpend) / income * 100);

    InsightSeverity severity = InsightSeverity.neutral;
    if (savingsRate >= 20) {
      severity = InsightSeverity.positive;
    } else if (savingsRate < 10) {
      severity = InsightSeverity.warning;
    }

    return Insight(
      id: UuidGenerator.generate(),
      type: InsightType.savingsRate,
      title: 'Savings Rate',
      body: 'You\'ve saved ${savingsRate.round()}% of your income this month.',
      severity: severity,
      generatedAt: DateTime.now(),
    );
  }

  Insight? _ruleBudgetBreach(List<Transaction> txns, List<Budget> budgets) {
    if (budgets.isEmpty) return null;

    Budget? worstBreach;
    double maxOverrun = 0;

    for (final budget in budgets) {
      if (budget.isOverBudget) {
        final overrun = budget.currentSpent - budget.monthlyLimit;
        if (overrun > maxOverrun) {
          maxOverrun = overrun;
          worstBreach = budget;
        }
      }
    }

    if (worstBreach != null) {
      final categoryName = _getCategoryName(worstBreach.categoryId);
      final formattedAmount = CurrencyFormatter.formatAmountShort(maxOverrun);
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.budgetBreach,
        title: 'Budget Exceeded',
        body: 'You\'ve exceeded your $categoryName budget by $formattedAmount.',
        severity: InsightSeverity.warning,
        generatedAt: DateTime.now(),
        relatedCategoryId: worstBreach.categoryId,
      );
    }

    return null;
  }

  Insight? _ruleLateNightSpend(List<Transaction> txns) {
    final now = DateTime.now();
    final currentMonthTxns = txns
        .where(
            (t) => t.dateTime.month == now.month && t.dateTime.year == now.year)
        .toList();

    if (currentMonthTxns.isEmpty) return null;

    int lateNightCount = 0;
    for (final t in currentMonthTxns) {
      if (t.dateTime.hour >= 23 || t.dateTime.hour <= 4) {
        lateNightCount++;
      }
    }

    final percentage = (lateNightCount / currentMonthTxns.length) * 100;

    if (percentage > 10) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.lateNightSpend,
        title: 'Late Night Spender',
        body: '${percentage.round()}% of your orders happen after 11 PM.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
      );
    }

    return null;
  }

  Insight? _ruleSpendingFrequency(List<Transaction> txns) {
    if (txns.length < 10) return null;

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    final recentTxns =
        txns.where((t) => t.dateTime.isAfter(thirtyDaysAgo)).toList();

    if (recentTxns.isEmpty) return null;

    final daysWithSpend = recentTxns
        .map((t) => DateTime(t.dateTime.year, t.dateTime.month, t.dateTime.day))
        .toSet()
        .length;
    final averagePerDay =
        recentTxns.length / (daysWithSpend > 0 ? daysWithSpend : 1);

    if (averagePerDay > 3) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType
            .topMerchant, // Using topMerchant as proxy or adding new type if needed
        title: 'High Frequency',
        body:
            'You make ${averagePerDay.toStringAsFixed(1)} transactions per day on average. Frequent small spends add up!',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
      );
    }
    return null;
  }

  Insight? _ruleFixedVsVariable(List<Transaction> txns) {
    if (txns.length < 5) return null;

    final totalSpend =
        txns.fold<double>(0, (sum, t) => sum + t.effectiveAmount);
    if (totalSpend == 0) return null;

    // Fixed categories: Rent (3), Subscriptions (5), Utilities (if exists, but using Rent/Subs for now)
    final fixedSpend = txns
        .where((t) => t.categoryId == 3 || t.categoryId == 5)
        .fold<double>(0, (sum, t) => sum + t.effectiveAmount);

    final fixedRatio = fixedSpend / totalSpend;

    if (fixedRatio > 0.6) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.categorySpike,
        title: 'Fixed Costs Heavy',
        body:
            '${(fixedRatio * 100).round()}% of your spending is on fixed commitments like Rent and Subscriptions.',
        severity: InsightSeverity.neutral,
        generatedAt: DateTime.now(),
      );
    } else if (fixedRatio < 0.2 && totalSpend > 20000) {
      return Insight(
        id: UuidGenerator.generate(),
        type: InsightType.savingsRate,
        title: 'High Variable Spend',
        body:
            'Over 80% of your spending is variable. This is a great area to find potential savings!',
        severity: InsightSeverity.positive,
        generatedAt: DateTime.now(),
      );
    }

    return null;
  }

  String _getCategoryName(int categoryId) {
    final match = CategoryConstants.seedCategories
        .where((c) => c.id == categoryId)
        .firstOrNull;
    return match?.name ?? 'Other';
  }
}
