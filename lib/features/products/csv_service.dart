import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';

class CsvService {
  final AppDatabase db;
  CsvService(this.db);

  // --- EXPORT TO CSV ---
  Future<String> exportProductsToCsv() async {
    final products = await db.select(db.products).get();

    // 1. Build the CSV rows
    final rows = <List<dynamic>>[
      // Header row
      [
        'Name',
        'SKU',
        'Barcode',
        'CategoryID',
        'Purchase Price',
        'Selling Price',
        'Stock',
        'Min Stock',
        'Unit',
        'Tax %'
      ],
    ];

    for (final p in products) {
      rows.add([
        p.name,
        p.sku ?? '',
        p.barcode ?? '',
        p.categoryId ?? '',
        p.purchasePrice,
        p.sellingPrice,
        p.stockQuantity,
        p.minStockAlert,
        p.unitOfMeasure,
        p.taxRate,
      ]);
    }

    final csvString = const ListToCsvConverter().convert(rows);

    // 2. Save to a file in the Documents directory
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/products_export_${DateTime.now().millisecondsSinceEpoch}.csv');
    await file.writeAsString(csvString);

    return file.path;
  }

  // --- IMPORT FROM CSV ---
  Future<int> importProductsFromCsv() async {
    // 1. Pick the file
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result.isEmpty) {
      return 0; // User cancelled
    }

    final filePath = result.first.path;
    if (filePath == null) return 0;

    // 2. Read the file
    final file = File(filePath);
    final csvString = await file.readAsString();

    // 3. Parse the CSV
    final rows = const CsvToListConverter().convert(csvString);
    if (rows.isEmpty) return 0;

    // Skip the header row
    final dataRows = rows.skip(1).toList();
    int importedCount = 0;

    // 4. Insert into the database
    await db.transaction(() async {
      for (final row in dataRows) {
        try {
          final name = row[0].toString();
          if (name.isEmpty) continue; // Skip empty rows

          await db.into(db.products).insert(
                ProductsCompanion.insert(
                  name: name,
                  sku: Value(
                      row[1].toString().isEmpty ? null : row[1].toString()),
                  barcode: Value(
                      row[2].toString().isEmpty ? null : row[2].toString()),
                  categoryId: Value(int.tryParse(row[3].toString())),
                  purchasePrice:
                      Value(double.tryParse(row[4].toString()) ?? 0.0),
                  sellingPrice:
                      Value(double.tryParse(row[5].toString()) ?? 0.0),
                  stockQuantity: Value(int.tryParse(row[6].toString()) ?? 0),
                  minStockAlert: Value(int.tryParse(row[7].toString()) ?? 5),
                  unitOfMeasure: Value(
                      row[8].toString().isEmpty ? 'Piece' : row[8].toString()),
                  taxRate: Value(double.tryParse(row[9].toString()) ?? 0.0),
                ),
              );
          importedCount++;
        } catch (e) {
          // Skip rows that fail (e.g., duplicate barcodes)
        }
      }
    });

    return importedCount;
  }
}
