import 'package:flutter_gutter/flutter_gutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/database_service.dart' show PeriodData, PeriodDataHelper;
import '../states/periods.dart' show periodListProvider;

/// The range of periods selected with a [PeriodRangePicker], both ends are
/// inclusive.
typedef PeriodRange = ({PeriodData start, PeriodData end});

/// Picks a start and an end period, read from the database, with two
/// drop-downs.
///
/// Use [PeriodRangePicker.showAsBottomSheet] or
/// [PeriodRangePicker.showAsDialog] to show it. The end period is never before
/// the start period.
class PeriodRangePicker extends ConsumerStatefulWidget {
  /// The initially selected start period.
  final PeriodData? initialStart;

  /// The initially selected end period.
  final PeriodData? initialEnd;

  /// The title of the picker.
  final String titleText;

  const PeriodRangePicker({
    super.key,
    this.initialStart,
    this.initialEnd,
    this.titleText = "Tiết học",
  });

  /// Shows the picker in a modal bottom sheet.
  ///
  /// Returns the selected range, or null if the user cancels.
  static Future<PeriodRange?> showAsBottomSheet({
    required BuildContext context,
    PeriodData? initialStart,
    PeriodData? initialEnd,
    String titleText = "Tiết học",
  }) {
    return showModalBottomSheet<PeriodRange>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: PeriodRangePicker(
          initialStart: initialStart,
          initialEnd: initialEnd,
          titleText: titleText,
        ),
      ),
    );
  }

  /// Shows the picker in a dialog.
  ///
  /// Returns the selected range, or null if the user cancels.
  static Future<PeriodRange?> showAsDialog({
    required BuildContext context,
    PeriodData? initialStart,
    PeriodData? initialEnd,
    String titleText = "Tiết học",
  }) {
    return showDialog<PeriodRange>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: PeriodRangePicker(
            initialStart: initialStart,
            initialEnd: initialEnd,
            titleText: titleText,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<PeriodRangePicker> createState() => _PeriodRangePickerState();
}

class _PeriodRangePickerState extends ConsumerState<PeriodRangePicker> {
  PeriodData? _start;
  PeriodData? _end;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart;
    _end = widget.initialEnd;
    _clampEnd();
  }

  /// Moves the end period to the start period if it is before it.
  void _clampEnd() {
    final start = _start;
    final end = _end;
    if (start != null && end != null && end.id < start.id) _end = start;
  }

  @override
  Widget build(BuildContext context) {
    final periodsAsync = ref.watch(periodListProvider);
    switch (periodsAsync) {
      case AsyncLoading():
        return Padding(
          padding: EdgeInsets.all(context.gutter),
          child: const Center(
            heightFactor: 1,
            child: CircularProgressIndicator(),
          ),
        );

      case AsyncError(:final error):
        return Padding(
          padding: EdgeInsets.all(context.gutter),
          child: Text(error.toString()),
        );

      case AsyncData(value: final periods):
        return _buildPicker(context, periods);
    }
  }

  /// Builds the drop-downs to select from [periods], and the actions.
  Widget _buildPicker(BuildContext context, List<PeriodData> periods) {
    final navigator = Navigator.of(context);

    // The selected periods must be among the drop-down items
    PeriodData? find(PeriodData? period) {
      return periods.where((p) => p.id == period?.id).firstOrNull;
    }

    final start = find(_start);
    final end = find(_end);

    return SingleChildScrollView(
      padding: EdgeInsets.all(context.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.gutter,
        children: [
          Text(
            widget.titleText,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          _PeriodDropdown(
            labelText: "Tiết bắt đầu",
            periods: periods,
            value: start,
            onChanged: (period) => setState(() {
              _start = period;
              _clampEnd();
            }),
          ),
          _PeriodDropdown(
            labelText: "Tiết kết thúc",
            periods: [
              for (final period in periods)
                if (start == null || period.id >= start.id) period,
            ],
            value: end,
            onChanged: (period) => setState(() => _end = period),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: context.gutterSmall,
            children: [
              TextButton(
                onPressed: () => navigator.pop(),
                child: const Text("Hủy"),
              ),
              TextButton(
                onPressed: start == null || end == null
                    ? null
                    : () => navigator.pop((start: start, end: end)),
                child: const Text("Lưu"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A drop-down to select one of [periods].
class _PeriodDropdown extends StatelessWidget {
  final String labelText;
  final List<PeriodData> periods;
  final PeriodData? value;
  final ValueChanged<PeriodData?> onChanged;

  const _PeriodDropdown({
    required this.labelText,
    required this.periods,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<PeriodData>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: labelText),
      items: [
        for (final period in periods)
          DropdownMenuItem(
            value: period,
            child: Text(
              "Tiết ${period.id} (${period.humanize})",
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
