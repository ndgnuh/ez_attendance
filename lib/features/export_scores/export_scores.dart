/// Feature for exporting contribution and attendance score from a rule set
library;

import 'package:excel_plus/excel_plus.dart';

import '../../core/database/database.dart';
import '../../types/scoring_rules.dart';

/// The tier of the students listed in each `absent_N` column, by N.
///
/// No student has 4 "logical" absences, so `absent_4` is always empty.
const _tierByAbsentColumn = {
  1: AttendanceTier.absent1,
  2: AttendanceTier.absent2,
  3: AttendanceTier.absent3,
};

/// Builds an excel file with the attendance score of each of [students],
/// scored by [attendanceRule].
///
/// The first sheet has the score of each student. The second sheet has
/// [maxAbsents] columns, `absent_1`, `absent_2`, etc. Each one lists
/// the ids of the students at that tier, see [_tierByAbsentColumn]. Students
/// past the last column are not listed.
///
/// The [attendanceRecords] must be in session order, since [attendanceRule] counts
/// consecutive absences and lates.
Excel exportAttendanceScoreXlsx({
  required AttendanceScoringRule attendanceRule,
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
  required int maxAbsents,
}) {
  assert(maxAbsents <= _tierByAbsentColumn.length);
  final attendanceByStudent = _groupByStudent(
    students: students,
    attendanceRecords: attendanceRecords,
    valueOf: (record) => record.attendanceStatus,
  );
  final tiers = {
    for (final MapEntry(key: student, value: statuses)
        in attendanceByStudent.entries)
      student: attendanceRule.getTier(attendanceStatus: statuses),
  };

  // Sheet 1: score of each student
  final excel = _buildScoreXlsx(
    sheetName: "Chuyên cần",
    scoreHeader: "Điểm chuyên cần",
    scores: tiers.map(
      (student, tier) => MapEntry(student, IntCellValue(tier.toScore)),
    ),
  );

  // Sheet 2: student ids of each penalty tier
  final penaltySheet = excel["Đánh dấu vắng"];
  for (var absent = 1; absent <= maxAbsents; absent++) {
    final column = [
      "absent_$absent",
      for (final MapEntry(key: student, value: tier) in tiers.entries)
        if (tier == _tierByAbsentColumn[absent]) student.id,
    ];
    for (final (rowIndex, text) in column.indexed) {
      penaltySheet.updateCell(
        CellIndex.indexByColumnRow(columnIndex: absent - 1, rowIndex: rowIndex),
        TextCellValue(text),
      );
    }
  }
  return excel;
}

/// Builds an excel file with the contribution score of each of [students],
/// scored by [contributionRule] from their total number of contributions.
Excel exportContributionScoreXlsx({
  required ContributionScoringRule contributionRule,
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
}) {
  final contributionsByStudent = _groupByStudent(
    students: students,
    attendanceRecords: attendanceRecords,
    valueOf: (record) => record.numContributions,
  );
  return _buildScoreXlsx(
    sheetName: "Tích cực",
    scoreHeader: "Điểm tích cực",
    scores: {
      for (final MapEntry(key: student, value: contributions)
          in contributionsByStudent.entries)
        student: DoubleCellValue(
          contributionRule
              .getTier(contributions.fold(0, (total, count) => total + count))
              .toScore,
        ),
    },
  );
}

/// Groups the [valueOf] each of [attendanceRecords] by student, keeping the
/// order of the records.
///
/// A student without any record gets an empty list.
Map<StudentData, List<T>> _groupByStudent<T>({
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
  required T Function(AttendanceData) valueOf,
}) {
  final valuesById = <String, List<T>>{};
  for (final record in attendanceRecords) {
    valuesById.putIfAbsent(record.studentId, () => []).add(valueOf(record));
  }
  return {
    for (final student in students) student: valuesById[student.id] ?? [],
  };
}

/// Builds an excel file with a single sheet, which has one row for each
/// student of [scores].
Excel _buildScoreXlsx({
  required String sheetName,
  required String scoreHeader,
  required Map<StudentData, CellValue> scores,
}) {
  final excel = Excel.createExcel();
  excel.rename(excel.getDefaultSheet()!, sheetName);
  final sheet = excel[sheetName];
  sheet.appendRow([
    TextCellValue("MSSV"),
    TextCellValue("Họ và tên"),
    TextCellValue(scoreHeader),
  ]);
  for (final MapEntry(key: student, value: score) in scores.entries) {
    sheet.appendRow([
      TextCellValue(student.id),
      TextCellValue(student.name),
      score,
    ]);
  }
  return excel;
}
