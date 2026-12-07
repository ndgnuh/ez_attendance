import 'package:material_ui/material_ui.dart';

import '../../types/scoring_rules.dart';
import 'page_model.dart';

/// Holds the scoring rules being edited and the actions of the scoring input
/// page.
class ScoringInputPageScope extends StatefulWidget {
  /// The attendance scoring rule to start with.
  final AttendanceScoringRule initialAttendanceRule;

  /// The contribution scoring rule to start with.
  final ContributionScoringRule initialContributionRule;

  /// The first day of the date range to start with. The range starts
  /// limited if this or [initialEndDate] is given.
  final DateTime? initialStartDate;

  /// The last day of the date range to start with.
  final DateTime? initialEndDate;

  /// The widget below this scope in the tree.
  final Widget child;

  const ScoringInputPageScope({
    super.key,
    required this.initialAttendanceRule,
    required this.initialContributionRule,
    this.initialStartDate,
    this.initialEndDate,
    required this.child,
  });

  /// Returns the state of the nearest [ScoringInputPageScope].
  ///
  /// It does not make [context] depend on the scope; use [ScoringInputModel]
  /// to read the rules.
  static ScoringInputPageScopeState of(BuildContext context) {
    final state = context.findAncestorStateOfType<ScoringInputPageScopeState>();
    assert(state != null, 'No ScoringInputPageScope found in context');
    return state!;
  }

  @override
  State<ScoringInputPageScope> createState() => ScoringInputPageScopeState();
}

/// The state of [ScoringInputPageScope].
class ScoringInputPageScopeState extends State<ScoringInputPageScope> {
  late var _attendanceRule = widget.initialAttendanceRule;
  late var _contributionRule = widget.initialContributionRule;
  late var _shouldFilterDate =
      widget.initialStartDate != null || widget.initialEndDate != null;
  late DateTime? _startDate = widget.initialStartDate;
  late DateTime? _endDate = widget.initialEndDate;

  /// The first day of the date range as currently entered.
  DateTime? get startDate => _startDate;

  /// The last day of the date range as currently entered.
  DateTime? get endDate => _endDate;

  /// The rules as currently entered.
  ScoringRules get rules => (
    attendance: _attendanceRule,
    contribution: _contributionRule,
    startDate: _shouldFilterDate ? _startDate : null,
    endDate: _shouldFilterDate ? _endDate : null,
  );

  /// Sets whether the scored sessions are limited to the date range.
  void setShouldFilterDate(bool value) {
    setState(() => _shouldFilterDate = value);
  }

  /// Sets the first day of the date range; `null` leaves it open.
  void setStartDate(DateTime? date) {
    setState(() => _startDate = date);
  }

  /// Sets the last day of the date range; `null` leaves it open.
  void setEndDate(DateTime? date) {
    setState(() => _endDate = date);
  }

  /// Replaces the whole attendance scoring rule, e.g. with a preset.
  void setAttendanceRule(AttendanceScoringRule rule) {
    setState(() => _attendanceRule = rule);
  }

  /// Replaces the whole contribution scoring rule, e.g. with a preset.
  void setContributionRule(ContributionScoringRule rule) {
    setState(() => _contributionRule = rule);
  }

  /// Sets the absence count of [tier] (counted from 0) to [count].
  void setAbsentCount(int tier, int count) {
    final rule = _attendanceRule;
    setAttendanceRule(
      AttendanceScoringRule(
        absentCounts: _replaced(rule.absentCounts, tier, count),
        consecutiveLates: rule.consecutiveLates,
        consecutiveAbsentCounts: rule.consecutiveAbsentCounts,
      ),
    );
  }

  /// Sets the consecutive absence count of [tier] (counted from 0) to
  /// [count].
  void setConsecutiveAbsentCount(int tier, int count) {
    final rule = _attendanceRule;
    setAttendanceRule(
      AttendanceScoringRule(
        absentCounts: rule.absentCounts,
        consecutiveLates: rule.consecutiveLates,
        consecutiveAbsentCounts: _replaced(
          rule.consecutiveAbsentCounts,
          tier,
          count,
        ),
      ),
    );
  }

  /// Sets the consecutive late count of [tier] (counted from 0) to [count].
  void setConsecutiveLateCount(int tier, int count) {
    final rule = _attendanceRule;
    setAttendanceRule(
      AttendanceScoringRule(
        absentCounts: rule.absentCounts,
        consecutiveLates: _replaced(rule.consecutiveLates, tier, count),
        consecutiveAbsentCounts: rule.consecutiveAbsentCounts,
      ),
    );
  }

  /// Sets the contribution requirements; a `null` value is kept unchanged.
  void setContributionRequirements({int? firstTier, int? secondTier}) {
    final rule = _contributionRule;
    setContributionRule(
      ContributionScoringRule(
        firstTierRequirement: firstTier ?? rule.firstTierRequirement,
        secondTierRequirement: secondTier ?? rule.secondTierRequirement,
      ),
    );
  }

  /// Leaves the page, returning [rules] to the caller.
  void done() {
    Navigator.of(context).pop<ScoringRules>(rules);
  }

  /// Returns a copy of [counts] with the [index]-th value set to [value].
  static List<int> _replaced(List<int> counts, int index, int value) {
    return [...counts]..[index] = value;
  }

  @override
  Widget build(BuildContext context) {
    return ScoringInputModel(
      attendanceRule: _attendanceRule,
      contributionRule: _contributionRule,
      shouldFilterDate: _shouldFilterDate,
      startDate: _startDate,
      endDate: _endDate,
      child: widget.child,
    );
  }
}
