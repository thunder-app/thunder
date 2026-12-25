import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:thunder/src/core/persistence/persistence.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  const fileDialogChannel = MethodChannel('flutter_file_dialog');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory directory;
  late File file;

  /// Reads the instances from [path] on its own, without any WAL next to it.
  List<Object?> readInstances(String path) {
    final copy = File(path).copySync(join(directory.path, 'copy.sqlite'));
    final db = sqlite3.open(copy.path);
    try {
      expect(db.select('PRAGMA integrity_check').single.values.single, 'ok');
      return db.select('SELECT instance FROM accounts ORDER BY instance').map((row) => row['instance']).toList();
    } finally {
      db.close();
    }
  }

  Future<String> journalMode() async => (await database.customSelect('PRAGMA journal_mode').getSingle()).read<String>('journal_mode');

  Future<void> addAccount(String instance) => database.customStatement("INSERT INTO accounts (instance, anonymous, platform) VALUES ('$instance', 0, 'lemmy')");

  setUp(() {
    directory = Directory.systemTemp.createTempSync('thunder_database_test');
    file = File(join(directory.path, 'thunder.sqlite'));
    messenger.setMockMethodCallHandler(pathProviderChannel, (_) async => directory.path);
    initializeDatabase();
  });

  tearDown(() async {
    await database.close();
    messenger.setMockMethodCallHandler(pathProviderChannel, null);
    messenger.setMockMethodCallHandler(fileDialogChannel, null);
    directory.deleteSync(recursive: true);
  });

  test('switches an existing database to WAL and keeps its data', () async {
    await addAccount('existing.example');
    await database.customStatement('PRAGMA journal_mode = DELETE');
    await database.close();

    initializeDatabase();

    expect(await journalMode(), 'wal');
    final rows = await database.customSelect('SELECT instance FROM accounts').get();
    expect(rows.single.read<String>('instance'), 'existing.example');
  });

  test('opens in the current mode while another connection is using the database', () async {
    await addAccount('existing.example');
    await database.customStatement('PRAGMA journal_mode = DELETE');

    final other = sqlite3.open(file.path)..execute('BEGIN IMMEDIATE');
    final db = sqlite3.open(file.path);
    addTearDown(other.close);
    addTearDown(db.close);

    enableWriteAheadLog(db);

    expect(db.select('PRAGMA journal_mode').single.values.single, 'delete');
  });

  test('exports changes that are still in the WAL', () async {
    await addAccount('recent.example');
    expect(File('${file.path}-wal').lengthSync(), greaterThan(0));

    List<Object?>? exported;
    messenger.setMockMethodCallHandler(fileDialogChannel, (call) async {
      exported = readInstances((call.arguments as Map)['sourceFilePath'] as String);
      return 'saved';
    });

    expect(await exportDatabase(), 'saved');
    expect(exported, ['recent.example']);
  });

  test('imports a database without applying the previous WAL to it', () async {
    await addAccount('imported.example');
    await database.customSelect('PRAGMA wal_checkpoint(TRUNCATE)').get();
    final source = file.copySync(join(directory.path, 'source.sqlite'));
    await database.customStatement('DELETE FROM accounts');
    await addAccount('previous.example');
    messenger.setMockMethodCallHandler(fileDialogChannel, (_) async => source.path);

    expect(await importDatabase(), isTrue);

    final rows = await database.customSelect('SELECT instance FROM accounts').get();
    expect(rows.map((row) => row.read<String>('instance')), ['imported.example']);

    await database.close();
    expect(readInstances(file.path), ['imported.example']);
    initializeDatabase();
    expect(await journalMode(), 'wal');
  });

  for (final (description, damage) in [('is not readable', (List<int> bytes) => List.filled(bytes.length, 0)), ('is truncated', (List<int> bytes) => bytes.sublist(0, bytes.length ~/ 2))]) {
    test('recovers from a database that $description', () async {
      await addAccount('previous.example');
      await database.close();
      file.writeAsBytesSync(damage(file.readAsBytesSync()));
      for (final suffix in ['-journal', '-wal']) {
        File('${file.path}$suffix').writeAsStringSync('stale');
      }

      final error = await performDatabaseIntegrityChecks(initializeDatabase()).then<Object?>((_) => null, onError: (Object error) => error);
      expect(isDatabaseDamaged(error!), isTrue);

      await deleteLocalDatabase();
      await performDatabaseIntegrityChecks(initializeDatabase());

      expect(await database.customSelect('SELECT * FROM accounts').get(), isEmpty);
      expect(await journalMode(), 'wal');
    });
  }
}
