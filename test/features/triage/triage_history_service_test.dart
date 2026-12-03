import 'dart:async';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/triage/db/triage_history_store.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/features/triage/services/triage_history_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The real service, with a store whose write can be held open. The previous
/// session fires `save` without awaiting it, so a read has to join the queue.
class _BlockingStore extends TriageHistoryStore {
  final Completer<void> _gate = Completer<void>();
  String? value;

  new(super.db);

  @override
  Future<String?> readHistoryJson() async => value;

  @override
  Future<void> writeHistoryJson(String json) async {
    await _gate.future;
    value = json;
  }

  void release() => _gate.complete();
}

void main() {
  late AppDatabase db;
  late AppDatabaseProvider provider;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    provider = AppDatabaseProvider(injected: db);
  });

  tearDown(() async {
    await db.close();
  });

  TriageStep step(String id) => TriageStep(
    id: id,
    presetId: 'preset-1',
    presetName: 'Keep',
    entryUri: 'content://media/1',
    entryName: '1.jpg',
    actions: const [],
    changes: const [],
    createdAt: DateTime.utc(2026, 1, 1),
  );

  test('a read waits for the snapshot the previous session queued', () async {
    final store = _BlockingStore(db);
    final service = TriageHistoryService(provider: provider, storeFactory: () async => store);

    final saved = service.save([step('step-1')]);
    final loaded = service.load();
    // Let the queued write reach the store and block there.
    await Future<void>.delayed(Duration.zero);
    expect(store.value, isNull, reason: 'the write is still parked');

    store.release();
    await saved;
    final steps = await loaded;
    expect(steps.map((entry) => entry.id), ['step-1']);
  });
}
