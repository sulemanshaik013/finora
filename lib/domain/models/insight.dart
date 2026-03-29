import 'package:equatable/equatable.dart';

enum InsightType {
  categorySpike,
  topMerchant,
  subscriptionTotal,
  weekendVsWeekday,
  savingsRate,
  budgetBreach,
  lateNightSpend,
}

enum InsightSeverity { positive, neutral, warning }

class Insight extends Equatable {
  final String id; // UUID
  final InsightType type;
  final String title;
  final String body;
  final InsightSeverity severity;
  final DateTime generatedAt;
  final int? relatedCategoryId;

  const Insight({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.severity,
    required this.generatedAt,
    this.relatedCategoryId,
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
      ];
}
