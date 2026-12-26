import 'package:flutter_gutter/flutter_gutter.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../design.dart';
import 'page_model.dart';
import 'page_scope.dart';
import 'widgets.dart';

/// Shows the details of the course class with [id].
class CourseClassDetailsPage extends StatelessWidget {
  final int id;

  const CourseClassDetailsPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return CourseClassDetailsPageScope(
      courseClassId: id,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Thông tin lớp'),
        ),
        body: _DetailsBody(id: id),
      ),
    );
  }
}

/// The sections of the page, each one is a card of list tiles.
class _DetailsBody extends StatelessWidget {
  final int id;

  const _DetailsBody({required this.id});

  @override
  Widget build(BuildContext context) {
    final router = AppRouter(context);
    final scope = CourseClassDetailsPageScope.of(context);
    final classCode = CourseClassDetailsModel.classCodeOf(context);
    final course = CourseClassDetailsModel.courseOf(context);
    final semester = CourseClassDetailsModel.semesterOf(context);
    final error = Theme.of(context).colorScheme.error;

    final generalInfo = [
      ListTile(
        leading: const Icon(Symbols.tag),
        title: const Text("Mã lớp"),
        subtitle: Text(classCode),
      ),
      ListTile(
        leading: const Icon(Symbols.book),
        title: const Text("Học phần"),
        subtitle: Text("${course.id} - ${course.name}"),
      ),
      ListTile(
        leading: const Icon(Symbols.calendar_month),
        title: const Text("Học kỳ"),
        subtitle: Text(semester.name),
      ),
      ListTile(
        leading: const Icon(Symbols.patient_list),
        title: const Text("Danh sách lớp"),
        subtitle: const Text("Tới trang danh sách lớp"),
        trailing: const Icon(Symbols.chevron_forward),
        onTap: () => router.toCourseClassStudentList(id),
      ),
      ListTile(
        leading: const Icon(Symbols.co_present),
        title: const Text("Buổi học"),
        subtitle: const Text("Danh sách buổi học"),
        trailing: const Icon(Symbols.chevron_forward),
        onTap: () => router.toAttendanceSessionListPage(id),
      ),
      const LatestNoteTile(),
    ];

    const scheduleInfo = [LocationEditTile(), DayOfWeekTile(), PeriodsTile()];

    final exportZone = [
      ListTile(
        leading: const Icon(Symbols.download),
        title: const Text("Lưu điểm danh"),
        subtitle: const Text("Lưu file điểm danh của lớp"),
        onTap: () => scope.saveAttendanceFile(),
      ),
      ListTile(
        leading: const Icon(Symbols.download),
        title: const Text("Xuất điểm chuyên cần - tích cực"),
        subtitle: const Text("Tính điểm & xuất file XLSX để upload lên Số hóa"),
        onTap: () => scope.exportContributionScore(),
      ),
      ListTile(
        leading: const Icon(Symbols.share),
        title: const Text("Chia sẻ điểm danh"),
        subtitle: const Text("Chia sẻ file điểm danh của lớp"),
        onTap: () => scope.shareAttendanceFile(),
      ),
    ];

    final dangerZone = [
      ListTile(
        leading: Icon(Symbols.delete, color: error),
        title: Text("Xóa lớp", style: TextStyle(color: error)),
        onTap: () => _confirmAndDelete(context),
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(context.gutter),
      child: Column(
        spacing: context.gutter,
        children: [
          CardSection(title: "Thông tin chung", children: generalInfo),
          const CardSection(title: "Thời gian biểu", children: scheduleInfo),
          CardSection(title: "Ngoại vi", children: exportZone),
          CardSection(title: "Vùng nguy hiểm", children: dangerZone),
        ],
      ),
    );
  }
}

/// Asks the user to confirm, then deletes the course class and leaves the
/// page.
Future<void> _confirmAndDelete(BuildContext context) async {
  final scope = CourseClassDetailsPageScope.of(context);
  final navigator = Navigator.of(context);

  // Last confirmation
  final ok = await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text("Xóa lớp?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text("Hủy"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text("Xóa", style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    ),
  );

  // User does not confirm
  if (ok != true) {
    return;
  }

  await scope.deleteCourseClass();
  navigator.pop();
}
