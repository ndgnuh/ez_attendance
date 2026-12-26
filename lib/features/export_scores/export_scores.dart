/// Feature for exporting contribution and attendance score from a rule set
library;

import 'package:excel_plus/excel_plus.dart';

import '../../core/database/database.dart';
import '../../types/scoring_rules.dart';

/// Builds an excel file with the attendance score of each of [students],
/// scored by [attendanceRule].
///
/// The [attendanceRecords] must be in session order, since [attendanceRule] counts
/// consecutive absences and lates.
Excel exportAttendanceScoreXlsx({
  required AttendanceScoringRule attendanceRule,
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
}) {
  final attendanceByStudent = _groupByStudent(
    students: students,
    attendanceRecords: attendanceRecords,
    valueOf: (record) => record.attendanceStatus,
  );
  return _buildScoreXlsx(
    sheetName: "Chuyên cần",
    scoreHeader: "Điểm chuyên cần",
    scores: {
      for (final MapEntry(key: student, value: statuses)
          in attendanceByStudent.entries)
        student: IntCellValue(
          attendanceRule.getTier(attendanceStatus: statuses),
        ),
    },
  );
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
          contributionRule.score(
            contributions.fold(0, (total, count) => total + count),
          ),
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
