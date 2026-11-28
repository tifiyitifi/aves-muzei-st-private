import 'dart:convert';

import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/triage/db/triage_pad_store.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/services/common/services.dart';

/// Loads and saves the sorting pads.
///
/// One global pool, like the batch presets: a pad saved from any settings page
/// is immediately available to the next session. The default pad is bound by id,
/// so deleting it falls back to the first remaining pad instead of a null entry.
class TriagePadService {
  static const int defaultUndoLimit = 100;
  static const int minUndoLimit = 10;
  static const int maxUndoLimit = 200;

  final AppDatabaseProvider? provider;
  final BatchPresetService presetService;

  const new({this.provider, this.presetService = const BatchPresetService()});

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();

  Future<TriagePadStore> _store() async => TriagePadStore(await _provider.open());

  /// Every pad, newest-last. A corrupt pool is reported once and replaced by the
  /// seed on the next [defaultPad] call rather than crashing the settings page.
  Future<List<TriagePad>> pads() async {
    final store = await _store();
    final raw = await store.readPadsJson();
    if (raw == null || raw.trim().isEmpty) return const [];
    // A pad saved before per-button advance takes the old global switch for
    // every button, so upgrading does not change the flow.
    final defaultAdvance = await store.readLegacyAutoAdvance() ?? true;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final pads = <TriagePad>[];
      for (final value in decoded) {
        if (value is! Map) continue;
        final pad = TriagePad.tryFromJson(value, defaultAdvance: defaultAdvance);
        if (pad != null) pads.add(pad);
      }
      return pads;
    } catch (error, stack) {
      triageLog.w('failed to decode the sorting pads', error, stack);
      return const [];
    }
  }

  Future<TriagePad> ensureSeeded() async {
    // The three move presets are batch rows: seed them before the pad binds
    // them, so a fresh install opens a usable wheel.
    await presetService.profiles();
    final existing = await pads();
    if (existing.isNotEmpty) {
      final defaultId = await (await _store()).readDefaultPadId();
      return existing.firstWhere((pad) => pad.id == defaultId, orElse: () => existing.first);
    }
    final pad = TriagePad(
      id: 'default',
      layout: const TriagePadLayout(),
      slots: List<String>.from(TriagePad.defaultSeedPresetIds),
    );
    await savePads([pad], defaultPadId: pad.id);
    return pad;
  }

  Future<TriagePad> defaultPad() async {
    final existing = await pads();
    if (existing.isEmpty) return ensureSeeded();
    final store = await _store();
    final defaultId = await store.readDefaultPadId();
    final pad = existing.firstWhere((value) => value.id == defaultId, orElse: () => existing.first);
    if (defaultId != pad.id) await store.writeDefaultPadId(pad.id);
    return pad;
  }

  Future<String> defaultPadId() async {
    final existing = await pads();
    if (existing.isEmpty) return (await ensureSeeded()).id;
    final defaultId = await (await _store()).readDefaultPadId();
    return existing.any((pad) => pad.id == defaultId) ? defaultId! : existing.first.id;
  }

  Future<void> savePads(List<TriagePad> pads, {String? defaultPadId}) async {
    final store = await _store();
    await store.writePadsJson(jsonEncode(pads.map((pad) => pad.toJson()).toList(growable: false)));
    if (defaultPadId != null && defaultPadId.isNotEmpty) {
      await store.writeDefaultPadId(defaultPadId);
    }
  }

  Future<void> savePad(TriagePad pad) async {
    final store = await _store();
    final existing = await pads();
    final index = existing.indexWhere((value) => value.id == pad.id);
    if (index == -1) {
      existing.add(pad);
    } else {
      existing[index] = pad;
    }
    final currentDefault = await store.readDefaultPadId();
    final defaultId = currentDefault != null && existing.any((value) => value.id == currentDefault) ? currentDefault : existing.first.id;
    await savePads(existing, defaultPadId: defaultId);
  }

  Future<void> deletePad(String id) async {
    final store = await _store();
    final existing = await pads();
    existing.removeWhere((pad) => pad.id == id);
    final currentDefault = await store.readDefaultPadId();
    final defaultId = existing.isEmpty
        ? null
        : currentDefault == null || currentDefault == id
        ? existing.first.id
        : currentDefault;
    await savePads(existing, defaultPadId: defaultId);
  }

  Future<void> setDefaultPad(String id) async {
    await (await _store()).writeDefaultPadId(id);
  }

  Future<int> undoLimit() async {
    final value = await (await _store()).readUndoLimit();
    return (value ?? defaultUndoLimit).clamp(minUndoLimit, maxUndoLimit);
  }

  Future<void> setUndoLimit(int value) async {
    await (await _store()).writeUndoLimit(value.clamp(minUndoLimit, maxUndoLimit));
  }
}
