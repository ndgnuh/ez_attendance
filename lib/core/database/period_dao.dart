import 'package:drift/drift.dart';

import './database.dart';

extension PeriodDao on AppDatabase {
  /// Selects all the periods in ascending order.
  Selectable<PeriodData> selectPeriods() {
    return select(period)..orderBy([(p) => OrderingTerm.asc(p.id)]);
  }
}
