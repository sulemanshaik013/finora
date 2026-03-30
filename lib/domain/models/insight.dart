import 'package:equatable/equatable.dart';

enum InsightType {
  categorySpike,
  topMerchant,
  subscriptionTotal,
  weekendVsWeekday,
  savingsRate,
  budgetBreach,
  lateNightSpend,
  cashflow, // Net: income ₹X, spent ₹Y, saved ₹Z
  monthOverMonth, // Food up 40% vs last month
  unusualTransaction, // ₹8,500 at Amazon — 3x your usual spend there
  duplicateCharge, // Charged twice by Swiggy within 2 hrs
  refundTracking, // ₹499 refund from Netflix detected
  p2pTransfer, // You sent ₹2,000 to a personal contact
  atmWithdrawal, // 3 ATM withdrawals this month (₹7,000)
  internationalSpend, // USD 49.56 charged to your card
  balanceRunway, // At this rate, your account lasts X more days
  merchantLoyalty, // 78% of food spend at Swiggy alone
  velocityAlert, // Spending 2.4x faster than last week
  commitmentLoad, // 68% of spend is fixed EMIs/insurance
  morningSpend, // You spend ₹3,200 before 10am each month
  budgetAlert, // Approaching budget limit (90% used)
  noSpendStreak, // 5 days without any discretionary spend
}

enum InsightSeverity { positive, neutral, warning }

class Insight extends Equatable {
  final String id;
  final InsightType type;
  final String title;
  final String body;
  final InsightSeverity severity;
  final DateTime generatedAt;
  final int? relatedCategoryId;
  final double? metricValue;
  final double? compareValue;
  final String? metricLabel;

  const Insight({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.severity,
    required this.generatedAt,
    this.relatedCategoryId,
    this.metricValue,
    this.compareValue,
    this.metricLabel,
  });

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        body,
        severity,
        generatedAt,
        relatedCategoryId,
        metricValue,
        compareValue,
        metricLabel,
      ];
}
