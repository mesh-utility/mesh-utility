import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_utility/src/services/reax_database_backend_io.dart';
import 'package:reaxdb_dart/reaxdb_dart.dart';

// test/fixtures/reaxdb_1x was written by reaxdb_dart 1.4.1 through
// ReaxDB.simple(), with the same kinds of values the app stores.
void main() {
  late Directory work;

  setUp(() async {
    work = await Directory.systemTemp.createTemp('mesh-reax1x-');
  });

  tearDown(() async {
    if (await work.exists()) await work.delete(recursive: true);
  });

  Future<String> copyFixture() async {
    final target = Directory(
      '${work.path}${Platform.pathSeparator}mesh_utility',
    )..createSync();
    final source = Directory('test/fixtures/reaxdb_1x');
    await for (final entity in source.list(recursive: true)) {
      final rel = entity.path.substring(source.path.length + 1);
      final dest = '${target.path}${Platform.pathSeparator}$rel';
      if (entity is Directory) {
        Directory(dest).createSync(recursive: true);
      } else if (entity is File) {
        Directory(File(dest).parent.path).createSync(recursive: true);
        await entity.copy(dest);
      }
    }
    return target.path;
  }

  test('a database written by ReaxDB 1.x opens with the same data', () async {
    final path = await copyFixture();
    expect(await ReaxDB.inspect1x(path), isNotNull);

    final db = await openMeshSimpleDatabase(path);
    try {
      final blob = await db.get('scans:raw');
      expect(blob, isA<String>());
      final scans = jsonDecode(blob! as String) as List;
      expect(scans, hasLength(12));
      expect((scans.first as Map)['id'], 'scan0');

      final inline = await db.get('scans:raw:list');
      expect(inline, isA<List>());
      expect((inline! as List), hasLength(12));
      expect(await db.get('scans:raw:empty'), isEmpty);
      expect(await db.get('big:then:small'), isEmpty);

      final settings = await db.get('settings:app');
      expect(settings, isA<Map>());
      final settingsMap = settings! as Map;
      expect(settingsMap['units'], 'imperial');
      expect(settingsMap['snrMin'], -12.5);
      expect(settingsMap['on'], true);
      expect((settingsMap['nested'] as Map)['a'], [1, 2, 3]);

      final contacts = await db.get('contacts:radio:72A1AC8A');
      expect(contacts, isA<List>());
      expect((contacts! as List).whereType<Map>(), hasLength(2));

      final fix = await db.get('device:lastFix');
      expect((fix! as Map)['ts'], 1790000123456);
      expect(await db.get('updates:lastCheckMs'), 1790000000123);
      expect(await db.get('updates:skippedTag'), 'Alpha-27');
      expect(await db.get('settings:allDaysLoadGuard'), false);
      expect(await db.get('settings:batteryAsked'), true);
      expect(await db.get('overwrite:me'), 'second');
      expect(await db.get('missing:key'), isNull);

      await db.put('after:migration', 'ok');
    } finally {
      await db.close();
    }

    // The 1.x files are kept as a backup, and the new database reopens.
    final backups = work
        .listSync()
        .where((e) => e.path.contains('.1x-backup-'))
        .toList();
    expect(backups, isNotEmpty);
    expect(await ReaxDB.inspect1x(path), isNull);
    final reopened = await openMeshSimpleDatabase(path);
    try {
      expect(await reopened.get('after:migration'), 'ok');
      expect(await reopened.get('overwrite:me'), 'second');
    } finally {
      await reopened.close();
    }
  });

  test('a new install opens an empty database without migration', () async {
    final path = '${work.path}${Platform.pathSeparator}fresh';
    final db = await openMeshSimpleDatabase(path);
    try {
      expect(await db.get('scans:raw'), isNull);
      await db.put('k', 'v');
    } finally {
      await db.close();
    }
    expect(
      work.listSync().where((e) => e.path.contains('.1x-backup-')),
      isEmpty,
    );
  });
}
