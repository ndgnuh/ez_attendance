import 'package:flutter/services.dart';
import 'package:flutter_gutter/flutter_gutter.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/dialogs.dart';
import '../../types/scoring_rules.dart';
import 'page_model.dart';
import 'page_scope.dart';

/// Lets the user enter the attendance and contribution scoring rules.
///
/// The page is reusable: push it from anywhere and await the route's result.
/// Tapping done pops the entered [ScoringRules]; leaving otherwise pops
/// `null`.
class ScoringInputPage extends StatelessWidget {
  /// The title of the page.
  final String title;

  /// The attendance scoring rule to start with, defaults to
  /// [AttendanceScoringRule.defaultRule].
  final AttendanceScoringRule? initialAttendanceRule;

  /// The contribution scoring rule to start with, defaults to
  /// [ContributionScoringRule.strict].
  final ContributionScoringRule? initialContributionRule;

  /// The first day of the date range to start with. The range starts
  /// limited if this or [initialEndDate] is given.
  final DateTime? initialStartDate;

  /// The last day of the date range to start with.
  final DateTime? initialEndDate;

  const ScoringInputPage({
    super.key,
    this.title = "Luật tính điểm",
    this.initialAttendanceRule,
    this.initialContributionRule,
    this.initialStartDate,
    this.initialEndDate,
  });

  /// Pushes the page and returns the entered rules, or `null` if the user
  /// leaves without tapping done.
  static Future<ScoringRules?> push(
    BuildContext context, {
    String title = "Luật tính điểm",
    AttendanceScoringRule? initialAttendanceRule,
    ContributionScoringRule? initialContributionRule,
    DateTime? initialStartDate,
    DateTime? initialEndDate,
  }) {
    final route = MaterialPageRoute<ScoringRules>(
      builder: (context) => ScoringInputPage(
        title: title,
        initialAttendanceRule: initialAttendanceRule,
        initialContributionRule: initialContributionRule,
        initialStartDate: initialStartDate,
        initialEndDate: initialEndDate,
      ),
    );
    return Navigator.of(context).push<ScoringRules>(route);
  }

  @override
  Widget build(BuildContext context) {
    return ScoringInputPageScope(
      initialAttendanceRule:
          initialAttendanceRule ?? AttendanceScoringRule.defaultRule(),
      initialContributionRule:
          initialContributionRule ?? ContributionScoringRule.strict(),
      initialStartDate: initialStartDate,
      initialEndDate: initialEndDate,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: EdgeInsets.all(context.gutter),
          children: [
            const _SectionTitle("Thời gian"),
            SizedBox(height: context.gutterSmall),
            const _DateRangeCard(),
            SizedBox(height: context.gutter),
            const _SectionTitle("Chuyên cần"),
            SizedBox(height: context.gutterSmall),
            const _AttendanceRuleCard(),
            SizedBox(height: context.gutter),
            const _SectionTitle("Lên bảng"),
            SizedBox(height: context.gutterSmall),
            const _ContributionRuleCard(),
          ],
        ),
        bottomNavigationBar: const _DoneButton(),
      ),
    );
  }
}

/// Pops the entered rules; it stays at the bottom of the page.
class _DoneButton extends StatelessWidget {
  const _DoneButton();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.gutter),
        child: FilledButton.icon(
          icon: const Icon(Symbols.check),
          label: const Text("Xong"),
          onPressed: () => ScoringInputPageScope.of(context).done(),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.titleSmall);
  }
}

/// Limits the scored sessions to a date range.
class _DateRangeCard extends StatelessWidget {
  const _DateRangeCard();

  @override
  Widget build(BuildContext context) {
    final shouldFilterDate = ScoringInputModel.shouldFilterDateOf(context);
    final scope = ScoringInputPageScope.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        spacing: context.gutter,
        children: [
          SwitchListTile(
            secondary: const Icon(Symbols.date_range),
            title: const Text("Giới hạn thời gian"),
            value: shouldFilterDate,
            onChanged: scope.setShouldFilterDate,
          ),
          if (shouldFilterDate)
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.gutter,
                0,
                context.gutter,
                context.gutter,
              ),
              child: Row(
                spacing: context.gutterSmall,
                children: const [
                  Expanded(child: _DateField(isStart: true)),
                  Expanded(child: _DateField(isStart: false)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows and picks the first day of the date range if [isStart], otherwise
/// the last day.
class _DateField extends StatelessWidget {
  static final _format = DateFormat("dd/MM/yyyy");

  final bool isStart;

  const _DateField({required this.isStart});

  @override
  Widget build(BuildContext context) {
    final date = isStart
        ? ScoringInputModel.startDateOf(context)
        : ScoringInputModel.endDateOf(context);
    final label = isStart ? "Từ ngày" : "Đến ngày";
    final scope = ScoringInputPageScope.of(context);
    final setDate = isStart ? scope.setStartDate : scope.setEndDate;
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () async {
        // Keep the start no later than the end.
        final picked = await showDatePicker(
          context: context,
          helpText: label,
          initialDate: date,
          firstDate: (isStart ? null : scope.startDate) ?? DateTime(2000),
          lastDate: (isStart ? scope.endDate : null) ?? DateTime(2100),
        );
        if (picked != null) setDate(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: false,
          suffixIcon: date == null
              ? null
              : IconButton(
                  icon: const Icon(Symbols.close),
                  tooltip: "Bỏ giới hạn",
                  onPressed: () => setDate(null),
                ),
        ),
        child: Text(
          date == null ? "Không giới hạn" : _format.format(date),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// Shows and edits the counts of each tier of the attendance scoring rule.
class _AttendanceRuleCard extends StatelessWidget {
  const _AttendanceRuleCard();

  @override
  Widget build(BuildContext context) {
    final rule = ScoringInputModel.attendanceRuleOf(context);
    final scope = ScoringInputPageScope.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          const _TierInfoTile(),
          _TierCountsTile(
            icon: Symbols.event_busy,
            label: "Số buổi vắng",
            counts: rule.absentCounts,
            onChanged: scope.setAbsentCount,
          ),
          _TierCountsTile(
            icon: Symbols.event_repeat,
            label: "Số buổi vắng liên tiếp",
            counts: rule.consecutiveAbsentCounts,
            onChanged: scope.setConsecutiveAbsentCount,
          ),
          _TierCountsTile(
            icon: Symbols.schedule,
            label: "Số buổi muộn liên tiếp",
            counts: rule.consecutiveLates,
            onChanged: scope.setConsecutiveLateCount,
          ),
        ],
      ),
    );
  }
}

/// Explains how the tiers of the attendance scoring rule give the score.
class _TierInfoTile extends StatelessWidget {
  const _TierInfoTile();

  @override
  Widget build(BuildContext context) {
    return const ListTile(
      leading: Icon(Symbols.info),
      title: Text("Điểm: 1 → 0 → -1 → -2"),
      subtitle: Text("Mỗi mức bị vi phạm trừ 1 điểm."),
    );
  }
}

/// A [label] with one chip per tier of [counts]; tapping a chip edits it.
class _TierCountsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<int> counts;
  final void Function(int tier, int count) onChanged;

  const _TierCountsTile({
    required this.icon,
    required this.label,
    required this.counts,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Wrap(
        spacing: context.gutterSmall,
        children: [
          for (final (tier, count) in counts.indexed)
            ActionChip(
              label: Text("Mức ${tier + 1}: $count"),
              onPressed: () async {
                final value = await _editCount(
                  context,
                  title: "$label (mức ${tier + 1})",
                  initialValue: count,
                );
                if (value != null) onChanged(tier, value);
              },
            ),
        ],
      ),
    );
  }
}

/// Shows and edits the requirements of the contribution scoring rule.
class _ContributionRuleCard extends StatelessWidget {
  const _ContributionRuleCard();

  @override
  Widget build(BuildContext context) {
    final rule = ScoringInputModel.contributionRuleOf(context);
    final scope = ScoringInputPageScope.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _RequirementTile(
            label: "Để được 0.5 điểm",
            count: rule.firstTierRequirement,
            onChanged: (v) => scope.setContributionRequirements(firstTier: v),
          ),
          _RequirementTile(
            label: "Để được 1 điểm",
            count: rule.secondTierRequirement,
            onChanged: (v) => scope.setContributionRequirements(secondTier: v),
          ),
          Padding(
            padding: EdgeInsets.all(context.gutterSmall),
            child: Row(
              spacing: context.gutterSmall,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => scope.setContributionRule(
                      ContributionScoringRule.strict(),
                    ),
                    child: const Text("Chặt"),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => scope.setContributionRule(
                      ContributionScoringRule.relax(),
                    ),
                    child: const Text("Nới lỏng"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A minimum number of contributions; tapping it edits the number.
class _RequirementTile extends StatelessWidget {
  final String label;
  final int count;
  final ValueChanged<int> onChanged;

  const _RequirementTile({
    required this.label,
    required this.count,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Symbols.co_present),
      title: Text(label),
      trailing: Text("≥ $count lần"),
      onTap: () async {
        final value = await _editCount(
          context,
          title: label,
          initialValue: count,
        );
        if (value != null) onChanged(value);
      },
    );
  }
}

/// Asks for a non-negative count, returning `null` if the user cancels or
/// enters nothing.
Future<int?> _editCount(
  BuildContext context, {
  required String title,
  required int initialValue,
}) async {
  final text = await showStringEditDialog(
    context: context,
    title: title,
    initialValue: "$initialValue",
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  );
  return text == null ? null : int.tryParse(text);
}
