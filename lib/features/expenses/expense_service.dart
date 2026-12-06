import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final expenseServiceProvider = Provider<ExpenseService>((ref) {
  return ExpenseService(ref.watch(databaseProvider));
});

/// Streams all expenses, newest first.
final expensesProvider = StreamProvider.autoDispose<List<Expense>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.expenses)..orderBy([(e) => OrderingTerm.desc(e.date)]))
      .watch();
});

/// Calculates total expenses for the dashboard/header.
final totalExpensesProvider = Provider.autoDispose<double>((ref) {
  final expensesAsync = ref.watch(expensesProvider);
  return expensesAsync.maybeWhen(
    data: (expenses) => expenses.fold(0.0, (sum, e) => sum + e.amount),
    orElse: () => 0.0,
  );
});

class ExpenseService {
  final AppDatabase db;
  ExpenseService(this.db);

  Future<int> addExpense({
    required String title,
    required double amount,
    required String category,
    String? notes,
  }) async {
    return db.into(db.expenses).insert(
          ExpensesCompanion.insert(
            title: title,
            amount: amount,
            category: category,
            notes: Value(notes),
          ),
        );
  }

  Future<void> deleteExpense(int id) async {
    await (db.delete(db.expenses)..where((e) => e.id.equals(id))).go();
  }
}
