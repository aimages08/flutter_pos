import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Streams all customers, alphabetically.
final customersProvider = StreamProvider.autoDispose<List<Customer>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.customers)..orderBy([(c) => OrderingTerm.asc(c.name)]))
      .watch();
});
