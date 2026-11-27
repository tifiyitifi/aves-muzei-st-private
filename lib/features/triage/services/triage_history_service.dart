import 'dart:async';
import 'dart:convert';

import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/triage/db/triage_history_store.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_journal.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/services/common/services.dart';

/// Reads and writes the undo journal across sessions.
///
/// Writes are serialized: a fast wheel can record two steps before the first
/// write finishes, and the last snapshot must win.
class TriageHistoryService implements TriageJournal {
  final AppDatabaseProvider? provider;

  /// Writes are serialized across instances: a session can start while the
  /// previous one is still flushing, and the last snapshot must win.
  static Future<void> _writeQueue = Future<void>.value();

  new({this.provider});

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();

  Future<TriageHistoryStore> _store() async => TriageHistoryStore(await _provider.open());

  /// The steps still worth offering, oldest first. A corrupt row is reported and
  /// treated as empty instead of blocking the wheel.
  Future<List<TriageStep>> load() async {
    try {
      final raw = await (await _store()).readHistoryJson();
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final steps = <TriageStep>[];
      for (final value in decoded) {
        if (value is! Map) continue;
        final step = TriageStep.tryFromJson(value);
        if (step != null) steps.add(step);
      }
      return steps;
    } catch (error, stack) {
      triageLog.w('failed to read the triage history', error, stack);
      return const [];
    }
  }

  @override
  Future<void> save(List<TriageStep> steps) {
    // Encode on the caller's stack so the snapshot cannot change under the
    // queued write.
    final payload = jsonEncode([for (final step in steps) step.toJson()]);
    _writeQueue = _writeQueue.then((_) => _write(payload));
    return _writeQueue;
  }

  Future<void> _write(String payload) async {
    try {
      await (await _store()).writeHistoryJson(payload);
    } catch (error, stack) {
      triageLog.w('failed to write the triage history', error, stack);
    }
  }
}
