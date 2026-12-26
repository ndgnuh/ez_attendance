/// This is for exporting attendance data
/// Provider the [classAttendanceXlsxProvider] provider, this is the
/// exported attendance file
library;

import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:riverpod/riverpod.dart';

import '../../../types/enums.dart';
import '../../attendance/domain/dao.dart';
import '../../export_scores/export_scores.dart';
import '../../../states/course_classes.dart';

/// Provide the exported xlsx file for the course-class's attendance data
final classAttendanceXlsxProvider = FutureProvider.family(
  (ref, int courseClassId) async {
    final data = await ref.watch(_exportDataProvider(courseClassId).future);
    final bytes = await Isolate.run(
      () => Uint8List.fromList(
        exportAttendanceAndContribution(
          students: data.studentList,
          sessions: data.sessionList,
          attendanceRecords: data.attendanceList,
        ).encode()!,
      ),
    );
    final courseClass = await ref.watch(_classProvider(courseClassId).future);
    final name = "CCTC-${courseClass.classCode}";
    return NamedFile(name: name, bytes: bytes, extension: "xlsx");
  },
);

/// Provide exported xlsx file for the whole semesters
final semesterAttendanceXlsxProvider = FutureProvider.family(
  (Ref ref, int semesterId) async {
    final ids = await ref.watch(classIdsBySemesterProvider(semesterId).future);

    final archive = Archive();
    for (final id in ids) {
      final xlsx = await ref.watch(classAttendanceXlsxProvider(id).future);
      final file = ArchiveFile(xlsx.path, xlsx.bytes.length, xlsx.bytes);
      archive.addFile(file);
    }

    /// Pack into a zipped file
    final format = DateFormat("yyyy-MM-dd");
    final name = "CCTC-${format.format(DateTime.now())}.zip";
    final encoder = ZipEncoder();
    final zipData = encoder.encode(archive);
    final zipFile = NamedFile(name: name, bytes: zipData as Uint8List);

    /// Yield
    return zipFile;
  },
);

/// Provider [List] of [AttendanceData] that belongs to the course class
/// Use join between [SessionData].
final _attendanceProvider = StreamProvider.family(
  (ref, int courseClassId) async* {
    final db = await ref.watch(databaseProvider.future);

    /// Session Ids that belong to course class
    final stmtSessionIds = db.selectOnly(db.session);
    stmtSessionIds.where(db.session.courseClassId.equals(courseClassId));
    stmtSessionIds.addColumns({db.session.id});

    /// Get [AttendanceData] belongs to the selected sessions
    final stmt = db.select(db.attendance);
    stmt.where((r) => r.sessionId.isInQuery(stmtSessionIds));

    await for (final attendanceList in stmt.watch()) {
      yield attendanceList;
    }
  },
);

//   attendanceTable(int courseClassId) async {
//     final stmtSessionIds = select(session);
//     stmtSessionIds.where((s) => s.courseClassId.equals(courseClassId));
//     final sessionIds = await stmtSessionIds.map((s) => s.id).get();
//
//     /// Student columns
//     var stmtStudents = selectOnly(student).join([
//       innerJoin(registration, student.id.equalsExp(registration.studentId)),
//     ]);
//     stmtSessionIds.addColumns([student.id, student.name]);
//
//     for (final sessionId in sessionIds) {
//       /// Addition statement
//       final stmtAddition = selectOnly(attendance);
//       stmtAddition.where(session.id.equals(sessionId));
//       stmtAddition.addColumns({
//         attendance.studentId,
//         attendance.attendanceStatus,
//       });
//
//       stmtStudents = stmtStudents.join([leftOuterJoin(stmtAddition.table, on)]);
//     }
//   }
// }

/// Provide the course class info base on [courseClassId]
final _classProvider = StreamProvider.family(
  (ref, int courseClassId) async* {
    final db = await ref.watch(databaseProvider.future);
    final stmt = db.select(db.courseClass);
    stmt.where((row) => row.id.equals(courseClassId));

    await for (final courseClass in stmt.watchSingle()) {
      yield courseClass;
    }
  },
);

/// Provider the [_ExportedData] for the output excel
final _exportDataProvider = StreamProvider.family((
  ref,
  int courseClassId,
) async* {
  final studentListProvider = _studentsProvider(courseClassId);
  final attendanceListProvider = _attendanceProvider(courseClassId);
  final sessionListProvider = _sessionsProvider(courseClassId);

  final studentList = await ref.watch(studentListProvider.future);
  final attendanceList = await ref.watch(attendanceListProvider.future);
  final sessionList = await ref.watch(sessionListProvider.future);

  yield _ExportedData(
    studentList: studentList,
    attendanceList: attendanceList,
    sessionList: sessionList,
  );
});

/// Provide [List] of [SessionData] that belongs to a course class
/// base on the [courseClassId].
final _sessionsProvider = StreamProvider.family(
  (ref, int courseClassId) async* {
    final db = await ref.watch(databaseProvider.future);
    final stmt = db.select(db.session)..where((row) {
      return row.courseClassId.equals(courseClassId);
    });
    stmt.orderBy([(session) => OrderingTerm.asc(db.session.startTime)]);

    await for (final sessions in stmt.watch()) {
      yield sessions;
    }
  },
);

/// Provide [List] of [StudentData] that registered in a course class.
final _studentsProvider = StreamProvider.family(
  (ref, int courseClassId) async* {
    final db = await ref.watch(databaseProvider.future);

    /// Query for list of student ids belongs to the class
    final stmtStudentIds = db.selectOnly(db.registration);
    stmtStudentIds.addColumns({db.registration.studentId});
    stmtStudentIds.where(db.registration.courseClassId.equals(courseClassId));

    /// Query list of students in the selected IDs.
    final stmt = db.select(db.student);
    stmt.where((student) => student.id.isInQuery(stmtStudentIds));
    stmt.orderBy([
      (student) => OrderingTerm.asc(student.sortKey),
    ]);

    await for (final students in stmt.watch()) {
      yield students;
    }
  },
);

/// Export attendance data
class _ExportedData {
  final List<StudentData> studentList;
  final List<AttendanceData> attendanceList;
  final List<SessionData> sessionList;

  const _ExportedData({
    required this.studentList,
    required this.attendanceList,
    required this.sessionList,
  });
}
