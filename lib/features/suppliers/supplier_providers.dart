import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Streams all suppliers, alphabetically.
final suppliersProvider = StreamProvider.autoDispose<List<Supplier>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.suppliers)..orderBy([(s) => OrderingTerm.asc(s.name)]))
      .watch();
});
