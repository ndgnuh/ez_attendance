import 'package:drift/drift.dart';

import '../../types/enums.dart';
import '../database_service.dart';

extension AttendanceDao on AppDatabase {
  /// Join each student of the course class with [classId] to each session of
  /// the class and to the student's attendance record of that session.
  ///
  /// Sessions with [Session.ignoreAttendance] are joined only if
  /// [includeIgnoredSessions]. The session and attendance columns are `null`
  /// when the class has no session or the student has no record.
  JoinedSelectStatement _classAttendanceRecords(
    int classId, {
    required bool includeIgnoredSessions,
  }) {
    var sessionOfClass = session.courseClassId.equalsExp(
      registration.courseClassId,
    );
    if (!includeIgnoredSessions) {
      sessionOfClass = sessionOfClass & session.ignoreAttendance.equals(false);
    }
    final stmt = select(registration).join([
      innerJoin(student, student.id.equalsExp(registration.studentId)),
      leftOuterJoin(session, sessionOfClass),
      leftOuterJoin(
        attendance,
        attendance.sessionId.equalsExp(session.id) &
            attendance.studentId.equalsExp(registration.studentId),
      ),
    ]);
    stmt.where(registration.courseClassId.equals(classId));
    return stmt;
  }

  /// Query the attendance status of each student of the course class with
  /// [classId], for every session in [Session.startTime] order.
  ///
  /// Sessions with [Session.ignoreAttendance] are skipped. A session without
  /// a record for a student gives [AttendanceStatus.unknown], so every list
  /// has one status per session. Students are in [Student.sortKey] order.
  ///
  /// The query has a single result; read it with `getSingle` or
  /// `watchSingle`.
  Selectable<Map<StudentData, List<AttendanceStatus>>> queryAttendanceStatuses(
    int classId,
  ) {
    final stmt = _classAttendanceRecords(
      classId,
      includeIgnoredSessions: false,
    );
    stmt.orderBy([
      OrderingTerm.asc(student.sortKey),
      OrderingTerm.asc(student.id),
      OrderingTerm.asc(session.startTime),
    ]);

    return _FoldedSelectable(stmt, (rows) {
      final result = <StudentData, List<AttendanceStatus>>{};
      for (final row in rows) {
        final statuses = result.putIfAbsent(row.readTable(student), () => []);
        // A student without any session still gets an empty list.
        if (row.readTableOrNull(session) == null) continue;
        final record = row.readTableOrNull(attendance);
        statuses.add(record?.attendanceStatus ?? AttendanceStatus.unknown);
      }
      return result;
    });
  }

  /// Query the total number of contributions of each student of the course
  /// class with [classId], over all of its sessions.
  ///
  /// Students without any contribution count `0`. Students are in
  /// [Student.sortKey] order.
  ///
  /// The query has a single result; read it with `getSingle` or
  /// `watchSingle`.
  Selectable<Map<StudentData, int>> queryContributionCounts(int classId) {
    final total = attendance.numContributions.sum();
    final stmt = _classAttendanceRecords(classId, includeIgnoredSessions: true);
    stmt.addColumns([total]);
    stmt.groupBy([student.id]);
    stmt.orderBy([
      OrderingTerm.asc(student.sortKey),
      OrderingTerm.asc(student.id),
    ]);

    return _FoldedSelectable(stmt, (rows) {
      return {
        for (final row in rows) row.readTable(student): row.read(total) ?? 0,
      };
    });
  }

  /// Query the attendance records of the course class with [classId], in
  /// [Session.startTime] order.
  ///
  /// Only sessions from the day of [startDate] to the end of the day of
  /// [endDate] are included; a `null` date leaves that end open. Sessions
  /// with [Session.ignoreAttendance] are included too.
  Selectable<AttendanceData> queryAttendanceRecords(
    int classId, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final stmt = select(attendance).join([
      innerJoin(
        session,
        session.id.equalsExp(attendance.sessionId),
        useColumns: false,
      ),
    ]);
    stmt.where(session.courseClassId.equals(classId));
    if (startDate != null) {
      final from = DateTime(startDate.year, startDate.month, startDate.day);
      stmt.where(session.startTime.isBiggerOrEqualValue(from));
    }
    if (endDate != null) {
      final until = DateTime(endDate.year, endDate.month, endDate.day + 1);
      stmt.where(session.startTime.isSmallerThanValue(until));
    }
    stmt.orderBy([OrderingTerm.asc(session.startTime)]);
    return stmt.map((row) => row.readTable(attendance));
  }
}

/// A [Selectable] with a single result, made by folding all the rows of
/// [_source] with [_fold].
class _FoldedSelectable<R, T> extends Selectable<T> {
  final Selectable<R> _source;
  final T Function(List<R> rows) _fold;

  _FoldedSelectable(this._source, this._fold);

  @override
  Future<List<T>> get() async => [_fold(await _source.get())];

  @override
  Stream<List<T>> watch() => _source.watch().map((rows) => [_fold(rows)]);
}
