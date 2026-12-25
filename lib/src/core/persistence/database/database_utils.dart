import 'dart:io';

import 'package:flutter/foundation.dart';

// The stable export of DriftRemoteException (drift/isolate.dart) does not support web.
// ignore: experimental_member_use
import 'package:drift/remote.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

import 'package:thunder/src/core/persistence/database/database.dart';
import 'package:thunder/src/core/persistence/database/initialization.dart';

/// Exports the database to a file.
Future<String?> exportDatabase() async {
  // Write any pending changes from the WAL to the db file before exporting it
  final checkpoint = await database.customSelect('PRAGMA wal_checkpoint(TRUNCATE)').getSingle();
  if (checkpoint.read<int>('busy') != 0) {
    debugPrint('Error exporting sqlite db: the database is busy');
    return null;
  }

  final directory = await getApplicationDocumentsDirectory();
  final file = File(join(directory.path, 'thunder.sqlite'));

  return await FlutterFileDialog.saveFile(
    params: SaveFileDialogParams(mimeTypesFilter: ['application/octet-stream'], sourceFilePath: file.path, fileName: 'thunder.sqlite'),
  );
}

/// Imports the database from a file.
Future<bool> importDatabase() async {
  final path = await FlutterFileDialog.pickFile(params: const OpenFileDialogParams(fileExtensionsFilter: ['sqlite']));

  if (path != null) {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(join(directory.path, 'thunder.sqlite'));

    try {
      // Read the selected db file
      final bytes = await File(path).readAsBytes();

      // Remove the existing WAL so that it isn't applied to the imported db. It is enabled again the next time the db is opened.
      await database.customStatement('PRAGMA journal_mode = DELETE');

      // Write the file out the location we read it from
      await file.writeAsBytes(bytes, flush: true);

      // Since the db calls go straight to the file, we don't need to reload anything
      return true;
    } catch (e) {
      debugPrint('Error importing sqlite db: $e');
    }
  } else {
    debugPrint('Database import operation cancelled by user.');
  }

  return false;
}

/// Returns true if the [error] was caused by a damaged database file.
bool isDatabaseDamaged(Object error) {
  final cause = error is DriftRemoteException ? error.remoteCause : error;
  return cause is SqliteException && (cause.resultCode == SqlError.SQLITE_NOTADB || cause.resultCode == SqlError.SQLITE_CORRUPT);
}

/// Deletes the local database. A new one is created the next time the database is initialized.
Future<void> deleteLocalDatabase() async {
  await database.close();

  final directory = await getApplicationDocumentsDirectory();
  final file = File(join(directory.path, 'thunder.sqlite'));

  if (await file.exists()) await file.delete();
}

/// Performs integrity checks on the database to ensure it is in a consistent state.
Future<void> performDatabaseIntegrityChecks(AppDatabase appDatabase) async {
  await appDatabase.customStatement("UPDATE accounts SET platform = 'lemmy' WHERE platform IS NULL");
}
