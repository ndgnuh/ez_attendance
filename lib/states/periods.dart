import 'package:riverpod/riverpod.dart';

import '../core/database_service.dart';

/// Provides all the periods in ascending order
final periodListProvider = StreamProvider((ref) async* {
  final db = await ref.watch(databaseProvider.future);
  yield* db.selectPeriods().watch();
});
