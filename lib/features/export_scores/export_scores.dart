/// Feature for exporting contribution and attendance score from a rule set
library;

import 'dart:math' as math;

import 'package:excel_plus/excel_plus.dart';
import 'package:intl/intl.dart';

import '../../core/database/database.dart';
import '../../types/enums.dart';
import '../../types/scoring_rules.dart';

/// Builds an excel file with the contribution and attendance scores of each
/// of [students].
///
/// The contribution sheet always comes first, before the attendance sheets.
/// The [contributionRecords] and [attendanceRecords] are separate since a
/// session may be ignored for attendance only. The [sessions] are those of
/// the [contributionRecords], including the ignored ones.
///
/// See [exportContributionScore], [exportAttendanceScore] and
/// [exportActualAbsents] for the content of the sheets.
Excel exportScores({
  required ContributionScoringRule contributionRule,
  required AttendanceScoringRule attendanceRule,
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> contributionRecords,
  required List<AttendanceData> attendanceRecords,
  required int maxAbsents,
}) {
  final excel = Excel.createExcel();
  const contributionSheetName = "Tích cực";
  excel.rename(excel.getDefaultSheet()!, contributionSheetName);

  exportContributionScore(
    sheet: excel[contributionSheetName],
    contributionRule: contributionRule,
    students: students,
    attendanceRecords: contributionRecords,
  );
  exportAttendanceScore(
    scoreSheet: excel["Chuyên cần"],
    absentSheet: excel["Đánh dấu vắng"],
    attendanceRule: attendanceRule,
    students: students,
    attendanceRecords: attendanceRecords,
    maxAbsents: maxAbsents,
  );
  exportActualAbsents(
    sheet: excel["Thực vắng"],
    students: students,
    sessions: [
      for (final session in sessions)
        if (!session.ignoreAttendance) session,
    ],
    attendanceRecords: attendanceRecords,
  );
  _writeAttendanceSheet(
    sheet: excel["Điểm danh"],
    students: students,
    sessions: sessions,
    attendanceRecords: attendanceRecords,
  );
  _writeContributionSheet(
    sheet: excel["Điểm tích cực"],
    students: students,
    sessions: sessions,
    attendanceRecords: contributionRecords,
  );
  return excel;
}

/// Builds an excel file with the attendance status and the number of
/// contributions of each of [students] in each of [sessions].
Excel exportAttendanceAndContribution({
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> attendanceRecords,
}) {
  final excel = Excel.createExcel();
  const attendanceSheetName = "Điểm danh";
  excel.rename(excel.getDefaultSheet()!, attendanceSheetName);

  _writeAttendanceSheet(
    sheet: excel[attendanceSheetName],
    students: students,
    sessions: sessions,
    attendanceRecords: attendanceRecords,
  );
  _writeContributionSheet(
    sheet: excel["Điểm tích cực"],
    students: students,
    sessions: sessions,
    attendanceRecords: attendanceRecords,
  );
  return excel;
}

/// Writes the attendance status of each of [students] in each of [sessions]
/// to [sheet].
///
/// Sessions with [SessionData.ignoreAttendance] are skipped.
void _writeAttendanceSheet({
  required Sheet sheet,
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> attendanceRecords,
}) {
  _writeSessionTable(
    sheet: sheet,
    students: students,
    sessions: [
      for (final session in sessions)
        if (!session.ignoreAttendance) session,
    ],
    attendanceRecords: attendanceRecords,
    valueOf: (record) => TextCellValue(
      switch (record?.attendanceStatus) {
        null || AttendanceStatus.unknown => "?",
        AttendanceStatus.present => "Có",
        AttendanceStatus.absent => "Vắng",
        AttendanceStatus.late => "Muộn",
        AttendanceStatus.excused => "Phép",
      },
    ),
  );
}

/// Writes the number of contributions of each of [students] in each of
/// [sessions] to [sheet].
void _writeContributionSheet({
  required Sheet sheet,
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> attendanceRecords,
}) {
  _writeSessionTable(
    sheet: sheet,
    students: students,
    sessions: sessions,
    attendanceRecords: attendanceRecords,
    valueOf: (record) => IntCellValue(record?.numContributions ?? 0),
  );
}

/// Writes the attendance score of each of [students], scored by
/// [attendanceRule].
///
/// The [scoreSheet] has the score of each student. The [absentSheet] has
/// [maxAbsents] columns, `absent_1`, `absent_2`, etc. Each one lists
/// the ids of the students at that [AttendanceTier]. Students
/// past the last column are not listed.
///
/// The [attendanceRecords] must be in session order, since [attendanceRule] counts
/// consecutive absences and lates.
void exportAttendanceScore({
  required Sheet scoreSheet,
  required Sheet absentSheet,
  required AttendanceScoringRule attendanceRule,
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
  required int maxAbsents,
}) {
  assert(maxAbsents <= 4);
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

  // Score of each student
  _writeScores(
    sheet: scoreSheet,
    scoreHeader: "Điểm chuyên cần",
    scores: tiers.map(
      (student, tier) => MapEntry(student, IntCellValue(tier.toScore)),
    ),
  );

  // Student ids of each absent tier
  final absent1 = <String>[];
  final absent2 = <String>[];
  final absent3 = <String>[];
  for (final MapEntry(key: student, value: studentAttendanceTier)
      in tiers.entries) {
    switch (studentAttendanceTier) {
      case AttendanceTier.noPenalty:
        break;
      case AttendanceTier.absent1:
        absent1.add(student.id);
      case AttendanceTier.absent2:
        absent2.add(student.id);
      case AttendanceTier.absent3:
        absent3.add(student.id);
    }
  }

  // No tier has 4 absents, so the last column is always empty
  final columns = [
    ["absent_1", ...absent1],
    ["absent_2", ...absent2],
    ["absent_3", ...absent3],
    ["absent_4"],
  ];
  _writeColumns(absentSheet, columns.take(maxAbsents));
}

/// Writes the students that are actually absent from each of [sessions] to
/// [sheet].
///
/// There is one column for each session, with the date of the session and
/// then the ids of its absent students. Only [AttendanceStatus.absent]
/// counts, late and excused students are not listed.
void exportActualAbsents({
  required Sheet sheet,
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> attendanceRecords,
}) {
  final absents = {
    for (final record in attendanceRecords)
      if (record.attendanceStatus == AttendanceStatus.absent)
        (record.sessionId, record.studentId),
  };
  final dateFormat = DateFormat("dd-MM-yyyy");
  _writeColumns(sheet, [
    for (final session in sessions)
      [
        dateFormat.format(session.startTime),
        for (final student in students)
          if (absents.contains((session.id, student.id))) student.id,
      ],
  ]);
}

/// Writes the contribution score of each of [students] to [sheet], scored by
/// [contributionRule] from their total number of contributions.
void exportContributionScore({
  required Sheet sheet,
  required ContributionScoringRule contributionRule,
  required List<StudentData> students,
  required List<AttendanceData> attendanceRecords,
}) {
  final contributionsByStudent = _groupByStudent(
    students: students,
    attendanceRecords: attendanceRecords,
    valueOf: (record) => record.numContributions,
  );
  _writeScores(
    sheet: sheet,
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

/// Writes a table to [sheet], with one row for each of [students] and one
/// column for each of [sessions].
///
/// Each cell has the [valueOf] the record of the student in the session, or
/// of `null` if there is no record.
void _writeSessionTable({
  required Sheet sheet,
  required List<StudentData> students,
  required List<SessionData> sessions,
  required List<AttendanceData> attendanceRecords,
  required CellValue Function(AttendanceData? record) valueOf,
}) {
  final records = {
    for (final record in attendanceRecords)
      (record.sessionId, record.studentId): record,
  };
  final dateFormat = DateFormat("dd-MM-yyyy");
  final rows = <List<CellValue>>[
    [
      TextCellValue("MSSV"),
      TextCellValue("Họ và tên"),
      for (final session in sessions)
        TextCellValue(dateFormat.format(session.startTime)),
    ],
    for (final student in students)
      [
        TextCellValue(student.id),
        TextCellValue(student.name),
        for (final session in sessions)
          valueOf(records[(session.id, student.id)]),
      ],
  ];

  final baseStyle = CellStyle(
    verticalAlign: VerticalAlign.Center,
    horizontalAlign: HorizontalAlign.Center,
    fontFamily: "Times New Roman",
    fontSize: 11,
  );
  final headerStyle = baseStyle.copyWith(boldVal: true);
  final studentStyle = baseStyle.copyWith(
    horizontalAlignVal: HorizontalAlign.Left,
  );
  for (final (rowIndex, row) in rows.indexed) {
    for (final (columnIndex, value) in row.indexed) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(
          columnIndex: columnIndex,
          rowIndex: rowIndex,
        ),
        value,
        cellStyle: switch ((rowIndex, columnIndex)) {
          (0, _) => headerStyle,
          (_, 0 || 1) => studentStyle,
          _ => baseStyle,
        },
      );
    }

    // Setting the default row height instead breaks the Microsoft 365 web
    // view, so the height is set for every row
    sheet.setRowHeight(rowIndex, 18.0);
  }

  _setAutoWidth(sheet);
}

/// Sets the width of each column of [sheet] to fit its longest text.
void _setAutoWidth(Sheet sheet) {
  final rows = sheet.rows;
  for (var column = 0; column < sheet.maxColumns; column++) {
    final maxLength = rows
        .map((row) => row[column]?.value?.toString().length ?? 0)
        .fold(0, math.max);
    sheet.setColumnWidth(column, _calcAutoWidth(maxLength));
  }
}

/// Returns the width of a column whose longest text has [numChars]
/// characters.
///
/// This formula is from the source of the excel package.
double _calcAutoWidth(int numChars) {
  const padding = 1;
  return ((numChars * 7.0 + 9.0) / 7.0 * 256).truncate() / 256 + padding * 2;
}

/// Writes each of [columns] to [sheet], from the first row.
void _writeColumns(Sheet sheet, Iterable<List<String>> columns) {
  for (final (columnIndex, column) in columns.indexed) {
    for (final (rowIndex, text) in column.indexed) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(
          columnIndex: columnIndex,
          rowIndex: rowIndex,
        ),
        TextCellValue(text),
      );
    }
  }
  _setAutoWidth(sheet);
}

/// Writes a header row to [sheet], then one row for each student of [scores].
void _writeScores({
  required Sheet sheet,
  required String scoreHeader,
  required Map<StudentData, CellValue> scores,
}) {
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
  _setAutoWidth(sheet);
}
