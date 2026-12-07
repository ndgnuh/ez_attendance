import 'package:flutter/widgets.dart';

import '../../types/scoring_rules.dart';

/// The parts of [ScoringInputModel] a widget can depend on.
enum ScoringInputAspect {
  /// The attendance scoring rule.
  attendanceRule,

  /// The contribution scoring rule.
  contributionRule,

  /// Whether the scored sessions are limited to a date range.
  shouldFilterDate,

  /// The first day of the date range.
  startDate,

  /// The last day of the date range.
  endDate,
}

/// Provides the scoring rules being edited to the descendants of the scoring
/// input page.
///
/// Dependents register for a [ScoringInputAspect] and are only rebuilt when
/// that aspect changes.
class ScoringInputModel extends InheritedModel<ScoringInputAspect> {
  /// The attendance scoring rule being edited.
  final AttendanceScoringRule attendanceRule;

  /// The contribution scoring rule being edited.
  final ContributionScoringRule contributionRule;

  /// Whether the scored sessions are limited to the date range from
  /// [startDate] to [endDate].
  final bool shouldFilterDate;

  /// The first day of the date range, `null` if the range has no start.
  final DateTime? startDate;

  /// The last day of the date range, `null` if the range has no end.
  final DateTime? endDate;

  const ScoringInputModel({
    super.key,
    required this.attendanceRule,
    required this.contributionRule,
    required this.shouldFilterDate,
    required this.startDate,
    required this.endDate,
    required super.child,
  });

  /// Returns the nearest [ScoringInputModel] and makes [context] depend on
  /// [aspect].
  static ScoringInputModel of(
    BuildContext context, {
    ScoringInputAspect? aspect,
  }) {
    final model = InheritedModel.inheritFrom<ScoringInputModel>(
      context,
      aspect: aspect,
    );
    assert(model != null, 'No ScoringInputModel found in context');
    return model!;
  }

  /// Returns the attendance scoring rule and makes [context] depend on
  /// [ScoringInputAspect.attendanceRule].
  static AttendanceScoringRule attendanceRuleOf(BuildContext context) {
    return of(
      context,
      aspect: ScoringInputAspect.attendanceRule,
    ).attendanceRule;
  }

  /// Returns the contribution scoring rule and makes [context] depend on
  /// [ScoringInputAspect.contributionRule].
  static ContributionScoringRule contributionRuleOf(BuildContext context) {
    return of(
      context,
      aspect: ScoringInputAspect.contributionRule,
    ).contributionRule;
  }

  /// Returns whether the date range is limited and makes [context] depend on
  /// [ScoringInputAspect.shouldFilterDate].
  static bool shouldFilterDateOf(BuildContext context) {
    return of(
      context,
      aspect: ScoringInputAspect.shouldFilterDate,
    ).shouldFilterDate;
  }

  /// Returns the first day of the date range and makes [context] depend on
  /// [ScoringInputAspect.startDate].
  static DateTime? startDateOf(BuildContext context) {
    return of(context, aspect: ScoringInputAspect.startDate).startDate;
  }

  /// Returns the last day of the date range and makes [context] depend on
  /// [ScoringInputAspect.endDate].
  static DateTime? endDateOf(BuildContext context) {
    return of(context, aspect: ScoringInputAspect.endDate).endDate;
  }

  @override
  bool updateShouldNotify(ScoringInputModel oldWidget) {
    return attendanceRule != oldWidget.attendanceRule ||
        contributionRule != oldWidget.contributionRule ||
        shouldFilterDate != oldWidget.shouldFilterDate ||
        startDate != oldWidget.startDate ||
        endDate != oldWidget.endDate;
  }

  @override
  bool updateShouldNotifyDependent(
    ScoringInputModel oldWidget,
    Set<ScoringInputAspect> dependencies,
  ) {
    return dependencies.any(
      (aspect) => switch (aspect) {
        ScoringInputAspect.attendanceRule =>
          attendanceRule != oldWidget.attendanceRule,
        ScoringInputAspect.contributionRule =>
          contributionRule != oldWidget.contributionRule,
        ScoringInputAspect.shouldFilterDate =>
          shouldFilterDate != oldWidget.shouldFilterDate,
        ScoringInputAspect.startDate => startDate != oldWidget.startDate,
        ScoringInputAspect.endDate => endDate != oldWidget.endDate,
      },
    );
  }
}
