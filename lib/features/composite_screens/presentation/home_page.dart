import '../../gui/screens/timer_creation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_gutter/flutter_gutter.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router.dart';
import '../../../design.dart';
import '../../course_class_management/course_class_management.dart';

class HomePage extends StatelessWidget {
  final tabs = const [
    Tab(text: "Lớp học"),
    Tab(text: "Cài đặt"),
  ];

  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text("Trang chính"),
          actions: [
            TextButton.icon(
              onPressed:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TimerCreationScreen(),
                    ),
                  ),
              icon: Icon(Symbols.warning),
              label: Text("Hẹn giờ"),
            ),
          ],
          bottom: TabBar(
            tabs: tabs,
            isScrollable: true,
          ),
        ),
        body: TabBarView(
          children: [
            CourseClassListTabView(),
            _SettingsTab(),
          ],
        ),
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final router = AppRouter(context);
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.gutter),
      child: Column(
        children: [
          CourseClassManagementPanel(),
          CardSection(
            title: "Cài đặt",
            children: [
              ListTile(
                title: Text("Đồng bộ"),
                subtitle: Text("Đồng bộ thiết bị local"),
                onTap: () {
                  // router.toInitialSetupPage();
                },
              ),
              ListTile(
                title: Text("Cài đặt"),
                subtitle: Text("Tới trang cài đặt"),
                onTap: () {
                  router.toInitialSetupPage();
                },
              ),
              ListTile(
                title: Text("Trang nháp"),
                subtitle: Text("Thử nghiệm giao diện"),
                onTap: () => _showDraftPages(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows a bottom sheet listing the draft pages; tapping one opens it.
Future<void> _showDraftPages(BuildContext context) {
  final router = AppRouter(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      /// Closes the sheet, then opens a page with [open].
      void go(VoidCallback open) {
        Navigator.pop(sheetContext);
        open();
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Symbols.info),
              title: const Text("Thông tin lớp"),
              onTap: () => go(router.toDraftPage),
            ),
            ListTile(
              leading: const Icon(Symbols.rule),
              title: const Text("Luật tính điểm"),
              onTap: () => go(router.toScoringInputPage),
            ),
          ],
        ),
      );
    },
  );
}
