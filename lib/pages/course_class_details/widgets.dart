import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database_service.dart';
import '../../types/enums.dart';
import '../../shared/dialogs.dart';
import 'page_model.dart';
import 'page_scope.dart';

/// Shows and edits the day of week of the course class.
class DayOfWeekTile extends StatelessWidget {
  static const titleText = "Ngày học";

  const DayOfWeekTile({super.key});

  @override
  Widget build(BuildContext context) {
    final dayOfWeek = CourseClassDetailsModel.dayOfWeekOf(context);
    return ListTile(
      leading: const Icon(Symbols.event),
      title: const Text(titleText),
      subtitle: Text(dayOfWeek?.fullName ?? "Chưa có ngày học"),
      onTap: () async {
        final scope = CourseClassDetailsPageScope.of(context);
        final newValue = await showSelectionDialog(
          title: titleText,
          values: DayOfWeek.values,
          optionBuilder: (value) {
            return Text(value.fullName);
          },
        );
        if (null == newValue) return;
        await scope.updateDayOfWeek(newValue);
      },
    );
  }
}

/// Shows and edits the start and end periods of the course class.
///
/// Tapping it asks for the start period, then for the end period.
class PeriodsTile extends StatelessWidget {
  const PeriodsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final start = CourseClassDetailsModel.startPeriodOf(context);
    final end = CourseClassDetailsModel.endPeriodOf(context);

    final subtitleText = switch ((start, end)) {
      (null, null) => "Chưa có tiết học",
      (PeriodData start, PeriodData end) =>
        "Tiết ${start.id}–${end.id} "
            "(${start.humanizeStartTime} – ${end.humanizeEndTime})",
      _ => "Tiết ${start?.id ?? "?"}–${end?.id ?? "?"}",
    };

    return ListTile(
      leading: const Icon(Symbols.schedule),
      title: const Text("Tiết học"),
      subtitle: Text(subtitleText),
      onTap: () async {
        final scope = CourseClassDetailsPageScope.of(context);

        final newStart = await PeriodSelectionDialog.show<PeriodData>(
          titleText: "Tiết bắt đầu",
        );
        if (newStart == null) return;
        await scope.updatePeriods(startPeriod: newStart);

        final newEnd = await PeriodSelectionDialog.show<PeriodData>(
          titleText: "Tiết kết thúc",
        );
        if (newEnd == null) return;
        await scope.updatePeriods(endPeriod: newEnd);
      },
    );
  }
}

/// Shows and edits the class room (location) of the course class.
class LocationEditTile extends StatelessWidget {
  static const titleText = "Phòng học";

  const LocationEditTile({super.key});

  @override
  Widget build(BuildContext context) {
    final location = CourseClassDetailsModel.locationOf(context);
    return ListTile(
      leading: const Icon(Symbols.location_on),
      title: const Text(titleText),
      subtitle: Text(location ?? "Chưa có phòng học"),
      onTap: () async {
        final scope = CourseClassDetailsPageScope.of(context);
        final newLocation = await showStringEditDialog(
          title: titleText,
          initialValue: location ?? "",
        );
        if (null == newLocation) return;
        await scope.updateLocation(newLocation);
      },
    );
  }
}

/// Shows the latest progress note of the course class.
class LatestNoteTile extends StatelessWidget {
  const LatestNoteTile({super.key});

  @override
  Widget build(BuildContext context) {
    final latestNote = CourseClassDetailsModel.latestNoteOf(context);
    return ListTile(
      leading: const Icon(Symbols.notes),
      title: const Text("Tiến độ gần nhất"),
      subtitle: Text(latestNote ?? "Chưa có ghi chú"),
    );
  }
}
