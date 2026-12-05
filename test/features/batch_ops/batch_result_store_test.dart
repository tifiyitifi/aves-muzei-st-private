import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_result_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late BatchResultStore results;
  late BatchProfileStore profiles;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    results = BatchResultStore(db);
    profiles = BatchProfileStore(db);
  });

  tearDown(() => db.close());

  BatchResult result(String id, {String sourceUri = 'content://media/1', String? resultUri, DateTime? createdAt}) {
    return BatchResult(
      id: id,
      jobId: 'job',
      sourceEntryId: 1,
      sourceUri: sourceUri,
      sourcePath: '/storage/emulated/0/DCIM/1.jpg',
      sourceDirectory: '/storage/emulated/0/DCIM',
      sourceName: '1.jpg',
      resultUri: resultUri ?? 'content://media/$id',
      resultPath: '/storage/emulated/0/Pictures/aves_batch_results/$id.jpg',
      resultFileName: '$id.jpg',
      resultMimeType: 'image/jpeg',
      resultSizeBytes: 10,
      actionsJson: '[]',
      createdAt: createdAt ?? DateTime(2026),
      status: BatchResultStatus.pending,
    );
  }

  group('BatchResultStore', () {
    test('lists results newest first', () async {
      await results.insertResult(result('a', createdAt: DateTime(2026, 1, 1)));
      await results.insertResult(result('b', createdAt: DateTime(2026, 1, 2)));

      final rows = await results.getResults();
      expect([for (final row in rows) row.id], ['b', 'a']);
    });

    test('finds older pending results of one source', () async {
      await results.insertResult(result('a'));
      await results.insertResult(result('b'));
      await results.insertResult(result('other', sourceUri: 'content://media/2'));

      final siblings = await results.getPendingBySource('content://media/1', exceptId: 'b');
      expect([for (final row in siblings) row.id], ['a']);
    });

    test('rewrites where a result lives', () async {
      await results.insertResult(result('a'));
      await results.updateResultLocation(
        'a',
        uri: 'content://media/9',
        path: '/storage/emulated/0/Pictures/aves_batch_results/1.jpg',
        fileName: '1.jpg',
        mimeType: 'image/png',
        sizeBytes: 42,
      );

      final row = (await results.getResults()).single;
      expect(row.resultUri, 'content://media/9');
      expect(row.resultFileName, '1.jpg');
      expect(row.resultMimeType, 'image/png');
      expect(row.resultSizeBytes, 42);
    });

    test('deletes rows by id', () async {
      await results.insertResult(result('a'));
      await results.insertResult(result('b'));

      await results.deleteResults(['a']);
      expect([for (final row in await results.getResults()) row.id], ['b']);
    });
  });

  group('BatchProfileStore', () {
    test('seeds the three defaults and the three triage buckets once in one global list', () async {
      await profiles.ensureAllSeeded();
      await profiles.ensureAllSeeded();

      final all = await profiles.getProfiles();
      expect(all, hasLength(6));
      expect({for (final profile in all) profile.id}, {
        BatchProfileStore.defaultIdFor(BatchProfileKind.batch),
        BatchProfileStore.defaultIdFor(BatchProfileKind.share),
        BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper),
        ...BatchProfileStore.triageSeedIds,
      });
      final defaults = all.where((profile) => profile.kind != BatchProfileKind.triage);
      expect(defaults.every((profile) => profile.name.isEmpty), isTrue, reason: 'the localized default names live in the view');
      final triage = all.where((profile) => profile.kind == BatchProfileKind.triage).toList();
      expect(triage.every((profile) => profile.name.isEmpty), isTrue, reason: 'the sample-move label is localized by the view');
      expect(
        [for (final profile in triage) profile.actions.single.settings['relativePath']],
        ['Pictures/aves_batch_results/sample move 1', 'Pictures/aves_batch_results/sample move 2', 'Pictures/aves_batch_results/sample move 3'],
      );
    });

    test('the share and grouped seeds start with their sink and no action', () async {
      await profiles.ensureAllSeeded();

      final share = (await profiles.getProfilesOf(BatchProfileKind.share)).single;
      final grouped = (await profiles.getProfilesOf(BatchProfileKind.groupedWallpaper)).single;
      expect(share.actions, isEmpty);
      expect(grouped.actions, isEmpty);
      expect(share.sinkId, BatchSink.shareId);
      expect(grouped.sinkId, BatchSink.wallpaperId);
    });

    test('a preset added from one origin is in the global list', () async {
      await profiles.ensureAllSeeded();
      final now = DateTime(2026);
      await profiles.saveProfile(
        BatchProfile(
          id: 'custom',
          name: 'Custom',
          actionsJson: encodeBatchActions([BatchActions.footer()]),
          kind: BatchProfileKind.share,
          sortOrder: 10,
          isActive: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final all = await profiles.getProfiles();
      expect(all.map((profile) => profile.id), contains('custom'));
      expect(all, hasLength(7));
    });

    test('editing one seed leaves the other untouched', () async {
      await profiles.ensureAllSeeded();
      final share = (await profiles.getProfilesOf(BatchProfileKind.share)).single;
      await profiles.saveProfile(
        BatchProfile(
          id: share.id,
          name: 'Normal share',
          actionsJson: encodeBatchActions([BatchActions.footer()]),
          kind: BatchProfileKind.share,
          sortOrder: share.sortOrder,
          isActive: true,
          createdAt: share.createdAt,
          updatedAt: DateTime(2026),
        ),
      );

      expect((await profiles.getProfilesOf(BatchProfileKind.share)).single.id, share.id);
      final grouped = (await profiles.getProfilesOf(BatchProfileKind.groupedWallpaper)).single;
      expect(grouped.actions, isEmpty);
      expect(grouped.sinkId, BatchSink.wallpaperId);
    });

    test('the untouched seeded share profile gains its share sink', () async {
      final now = DateTime(2026);
      await profiles.saveProfile(
        BatchProfile(
          id: BatchProfileStore.defaultIdFor(BatchProfileKind.share),
          name: '',
          actionsJson: '[]',
          kind: BatchProfileKind.share,
          sortOrder: 0,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await profiles.ensureAllSeeded();
      final share = (await profiles.getProfilesOf(BatchProfileKind.share)).single;
      expect(share.actions, isEmpty);
      expect(share.sinkId, BatchSink.shareId);
    });

    test('round-trips a preset description and serial', () async {
      final now = DateTime(2026);
      await profiles.saveProfile(
        BatchProfile(
          id: 'described',
          name: 'Described',
          description: 'A note that does not fit in the name',
          serial: 5,
          actionsJson: '[]',
          kind: BatchProfileKind.share,
          sortOrder: 10,
          isActive: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final saved = (await profiles.getProfiles()).firstWhere((profile) => profile.id == 'described');
      expect(saved.description, 'A note that does not fit in the name');
      expect(saved.serial, 5);
    });

    test('monotonic serials do not reuse a deleted number', () async {
      Future<BatchProfile> save(int serial) async {
        final now = DateTime(2026);
        final profile = BatchProfile(
          id: 'p$serial',
          name: 'P$serial',
          serial: serial,
          actionsJson: '[]',
          kind: BatchProfileKind.batch,
          sortOrder: serial,
          isActive: false,
          createdAt: now,
          updatedAt: now,
        );
        await profiles.saveProfile(profile);
        return profile;
      }

      expect(await profiles.claimNextSerial(reuseGaps: false), 1);
      await save(1);
      expect(await profiles.claimNextSerial(reuseGaps: false), 2);
      await save(2);
      await profiles.deleteProfile('p2');

      expect(await profiles.claimNextSerial(reuseGaps: false), 3);
    });

    test('gap filling reuses the lowest free serial', () async {
      Future<void> save(int serial) async {
        final now = DateTime(2026);
        await profiles.saveProfile(
          BatchProfile(
            id: 'p$serial',
            name: 'P$serial',
            serial: serial,
            actionsJson: '[]',
            kind: BatchProfileKind.batch,
            sortOrder: serial,
            isActive: false,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await save(1);
      await save(3);
      expect(await profiles.claimNextSerial(reuseGaps: true), 2);
      await save(2);

      expect(await profiles.claimNextSerial(reuseGaps: true), 4);
    });

    test('upgrades an untouched triage seed to the sample move label and folder', () async {
      final now = DateTime(2026);
      for (var bucket = 1; bucket <= 3; bucket++) {
        await profiles.saveProfile(
          BatchProfile(
            id: 'triage-$bucket',
            name: '$bucket',
            actionsJson: encodeBatchActions([BatchActions.moveTo('Pictures/aves_batch_results/$bucket')]),
            kind: BatchProfileKind.triage,
            sortOrder: bucket - 1,
            isActive: false,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await profiles.ensureAllSeeded();

      final triage = await profiles.getProfilesOf(BatchProfileKind.triage);
      expect(triage.map((profile) => profile.name), everyElement(isEmpty));
      expect(
        [for (final profile in triage) profile.actions.single.settings['relativePath']],
        ['Pictures/aves_batch_results/sample move 1', 'Pictures/aves_batch_results/sample move 2', 'Pictures/aves_batch_results/sample move 3'],
      );
    });

    test('leaves a customized triage seed alone', () async {
      final now = DateTime(2026);
      for (var bucket = 1; bucket <= 3; bucket++) {
        await profiles.saveProfile(
          BatchProfile(
            id: 'triage-$bucket',
            name: bucket == 1 ? 'Keep' : '$bucket',
            actionsJson: encodeBatchActions([BatchActions.moveTo('Pictures/aves_batch_results/$bucket')]),
            kind: BatchProfileKind.triage,
            sortOrder: bucket - 1,
            isActive: false,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await profiles.ensureAllSeeded();

      final first = (await profiles.getProfilesOf(BatchProfileKind.triage)).firstWhere((profile) => profile.id == 'triage-1');
      expect(first.name, 'Keep');
      expect(first.actions.single.settings['relativePath'], 'Pictures/aves_batch_results/1');
    });

    test('deletes a profile without touching the files', () async {
      await profiles.ensureAllSeeded();
      await profiles.deleteProfile(BatchProfileStore.defaultProfileId);
      final all = await profiles.getProfiles();
      expect(all, hasLength(5));
      expect(all.map((profile) => profile.id), isNot(contains(BatchProfileStore.defaultProfileId)));
    });
  });
}
