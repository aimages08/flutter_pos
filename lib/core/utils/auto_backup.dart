import 'dart:io';
import 'package:flutter/foundation.dart'; // <-- Added for debugPrint
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class AutoBackupService {
  static Future<void> runStartupBackup() async {
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      final sourceFile = File(p.join(dbFolder.path, 'flutter_pos_v3.sqlite'));

      if (!await sourceFile.exists()) return; // No DB yet, skip

      // Create a backups folder inside the app documents
      final backupDir = Directory(p.join(dbFolder.path, 'backups'));
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      // 1. Create a new backup
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .substring(0, 19);
      final backupFile =
          File(p.join(backupDir.path, 'backup_$timestamp.sqlite'));
      await sourceFile.copy(backupFile.path);

      // 2. Delete old backups (keep only the last 7 days)
      final files = await backupDir
          .list()
          .where((f) => f.path.endsWith('.sqlite'))
          .toList();
      files.sort((a, b) => a.path.compareTo(b.path)); // Oldest first

      if (files.length > 7) {
        for (int i = 0; i < files.length - 7; i++) {
          await files[i].delete();
        }
      }
    } catch (e) {
      // Silent fail: Don't crash the app if backup fails
      debugPrint('Auto-backup failed: $e'); // <-- Changed from print
    }
  }
}
