import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService();
});

class BackupService {
  Future<String?> createBackup() async {
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      final sourceFile = File(p.join(dbFolder.path, 'flutter_pos_v3.sqlite'));

      if (!await sourceFile.exists()) {
        throw Exception('Current database not found.');
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final backupFile =
          File(p.join(dbFolder.path, 'backup_$timestamp.sqlite'));

      await sourceFile.copy(backupFile.path);
      return backupFile.path;
    } catch (e) {
      throw Exception('Backup failed: $e');
    }
  }

  Future<String?> restoreBackup() async {
    try {
      // FIXED: Removed .platform and dialogTitle for older file_picker versions
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );

      // FIXED: Changed result.files.isEmpty to result.isEmpty
      if (result.isEmpty) {
        return null; // User cancelled or selected nothing
      }

      // FIXED: Changed result.files.first.path to result.first.path
      final filePath = result.first.path;

      if (filePath == null) {
        throw Exception('Could not read the selected file path.');
      }

      final selectedFile = File(filePath);

      if (!await selectedFile.exists()) {
        throw Exception('Selected file does not exist.');
      }

      final dbFolder = await getApplicationDocumentsDirectory();
      final activeDbFile = File(p.join(dbFolder.path, 'flutter_pos_v3.sqlite'));

      await selectedFile.copy(activeDbFile.path);

      return activeDbFile.path;
    } catch (e) {
      throw Exception('Restore failed: $e');
    }
  }
}
