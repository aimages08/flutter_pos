import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final cashRegisterServiceProvider = Provider<CashRegisterService>((ref) {
  return CashRegisterService(ref.watch(databaseProvider));
});

/// Streams the currently open session (if any).
final activeSessionProvider =
    StreamProvider.autoDispose<CashRegisterSession?>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.cashRegisterSessions)
        ..where((s) => s.closedAt.isNull())
        ..limit(1))
      .watchSingleOrNull();
});

/// ADDED: Streams past closed sessions for the History tab
final cashRegisterHistoryProvider =
    StreamProvider.autoDispose<List<CashRegisterSession>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.cashRegisterSessions)
        ..where((s) => s.closedAt.isNotNull())
        ..orderBy([(s) => OrderingTerm.desc(s.closedAt)]))
      .watch();
});

class CashRegisterService {
  final AppDatabase db;
  CashRegisterService(this.db);

  Future<void> openRegister({
    required double openingBalance,
    required int userId,
  }) async {
    await db.into(db.cashRegisterSessions).insert(
          CashRegisterSessionsCompanion.insert(
            userId: userId,
            openingBalance: openingBalance,
          ),
        );
  }

  Future<void> closeRegister({
    required int sessionId,
    required double actualCash,
  }) async {
    await (db.update(db.cashRegisterSessions)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      CashRegisterSessionsCompanion(
        actualCash: Value(actualCash),
        closedAt: Value(DateTime.now()),
      ),
    );
  }
}
