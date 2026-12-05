import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/search_filters/model/search_assist.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the "recorded by a batch sink" condition of the search assist.
///
/// The sheet resolves the sink's result entry ids before returning, because the
/// assist is synchronous: the returned [CleanupTagAssist] carries the snapshot
/// and the filter later compiles to `e.id IN (...)`.
Future<SearchAssist?> showCleanupTagAssistSheet(BuildContext context, {required SearchAssist initial}) {
  return showModalBottomSheet<SearchAssist>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _CleanupTagAssistSheet(initial: initial),
  );
}

class _CleanupTagAssistSheet extends StatefulWidget {
  final SearchAssist initial;

  const new({required this.initial});

  @override
  State<_CleanupTagAssistSheet> createState() => _CleanupTagAssistSheetState();
}

class _CleanupTagAssistSheetState extends State<_CleanupTagAssistSheet> {
  List<BatchSink> _sinks = const [];
  final Map<String, int> _counts = {};
  String? _sinkId;
  Set<int> _entryIds = const {};
  bool _loading = true;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _sinkId = widget.initial.cleanupTag?.sinkId;
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final sinks = (await batchSinkService.sinks()).where((sink) => !sink.isNone).toList(growable: false);
      final counts = <String, int>{};
      for (final sink in sinks) {
        counts[sink.id] = await batchCleanupService.countForSink(sink);
      }
      final initial = _sinkId;
      if (!mounted) return;
      setState(() {
        _sinks = sinks;
        _counts
          ..clear()
          ..addAll(counts);
        _sinkId = initial != null && sinks.any((sink) => sink.id == initial) ? initial : sinks.firstOrNull?.id;
        _loading = false;
      });
      final sinkId = _sinkId;
      if (sinkId != null) await _resolve(sinkId);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolve(String sinkId) async {
    setState(() => _resolving = true);
    try {
      final store = await batchResultsService.store();
      final rows = await store.getBySink(sinkId);
      final entries = await batchResultsService.entriesForResults(rows);
      final ids = {for (final entry in entries.values) entry.id};
      if (!mounted || _sinkId != sinkId) return;
      setState(() {
        _entryIds = ids;
        _resolving = false;
      });
    } catch (_) {
      if (!mounted || _sinkId != sinkId) return;
      setState(() {
        _entryIds = const {};
        _resolving = false;
      });
    }
  }

  Future<void> _select(BatchSink sink) async {
    if (_sinkId == sink.id) return;
    setState(() {
      _sinkId = sink.id;
      _entryIds = const {};
    });
    await _resolve(sink.id);
  }

  void _confirm() {
    final sinkId = _sinkId;
    if (sinkId == null) return;
    final sink = _sinks.firstWhere((candidate) => candidate.id == sinkId);
    final tag = CleanupTagAssist(
      entryIds: (_entryIds.toList()..sort()),
      sinkId: sink.id,
      sinkName: batchSinkDisplayName(context, sink),
    );
    Navigator.maybeOf(context)?.pop(widget.initial.withCleanupTag(tag));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height * .7;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Text(l10n.searchAssistCleanupTagTitle, style: theme.textTheme.titleMedium),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 4),
                  child: Text(l10n.searchAssistCleanupTagSinksTitle, style: theme.textTheme.titleSmall),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                  )
                else
                  RadioGroup<String>(
                    groupValue: _sinkId,
                    onChanged: (id) {
                      final sink = _sinks.firstWhereOrNull((candidate) => candidate.id == id);
                      if (sink != null) unawaited(_select(sink));
                    },
                    child: Column(
                      children: [
                        for (final sink in _sinks)
                          RadioListTile<String>(
                            value: sink.id,
                            // A sink is a single choice: the condition names one
                            // container, so its retention and its rows stay scoped.
                            title: Text(batchSinkDisplayName(context, sink)),
                            subtitle: Text(l10n.searchAssistCleanupTagCount(_counts[sink.id] ?? 0)),
                          ),
                      ],
                    ),
                  ),
                if (!_loading && _sinks.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                    child: Text(l10n.searchAssistCleanupTagEmpty, style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading || _resolving || _entryIds.isEmpty ? null : _confirm,
                child: Text(l10n.searchAssistConfirm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
