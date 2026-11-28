import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/view/batch_results_navigation.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

enum _BannerAction { manage, openAlbum, hide }

/// The decisions offered while browsing one batch output folder.
///
/// It only appears when that folder itself is the current view, and it lists
/// only the rows recorded below [directory]: now that share copies are recorded
/// too, a single global pending list would offer actions on files the user
/// cannot see. "Not now" collapses the card instead of removing it: the waiting
/// count stays one tap away, because hiding a reminder is not a decision.
class BatchResultsBannerSliver extends StatefulWidget {
  final BatchResultsService service;

  /// Absolute path of the output album currently on screen.
  final String directory;

  const new({super.key, required this.directory, this.service = batchResultsService});

  @override
  State<BatchResultsBannerSliver> createState() => _BatchResultsBannerSliverState();
}

class _BatchResultsBannerSliverState extends State<BatchResultsBannerSliver> {
  List<BatchResult>? _pending;
  bool _collapsed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await widget.service.pruneMissingResults();
    final store = await widget.service.store();
    final pending = (await store.getPending()).where((result) => pContext.dirname(result.resultPath) == widget.directory).toList(growable: false);
    if (!mounted) return;
    setState(() => _pending = pending);
  }

  Future<void> _replace() async {
    final l10n = context.l10n;
    final targets = _pending ?? const <BatchResult>[];
    if (targets.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.batchResultsReplaceConfirmTitle),
        content: Text(l10n.batchResultsReplaceConfirmBody(targets.length)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.applyButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final outcome = await widget.service.replaceWithSource(targets);
      if (!mounted) return;
      final message = outcome.replaced == 0
          ? l10n.batchResultsActionFailed
          : outcome.cleanupPending > 0
              ? l10n.batchResultsReplacedWithCleanupPending(outcome.replaced, outcome.cleanupPending)
              : l10n.batchResultsReplaced(outcome.replaced);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _moveBack() async {
    final l10n = context.l10n;
    final targets = _pending ?? const <BatchResult>[];
    if (targets.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.batchResultsMoveBackConfirmTitle),
        content: Text(l10n.batchResultsMoveBackConfirmBody(targets.length)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.applyButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final moved = await widget.service.moveBack(targets);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(moved > 0 ? l10n.batchResultsMoved(moved) : l10n.batchResultsActionFailed)),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _manage() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BatchResultsPage()));
    await _load();
  }

  Future<void> _onMenu(_BannerAction action) async {
    switch (action) {
      case _BannerAction.manage:
        await _manage();
      case _BannerAction.openAlbum:
        await openBatchResultsAlbum(context, service: widget.service, directory: widget.directory);
      case _BannerAction.hide:
        setState(() => _collapsed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pending = _pending;
    if (pending == null || pending.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    final theme = Theme.of(context);
    const margin = EdgeInsets.fromLTRB(12, 8, 12, 4);
    if (_collapsed) {
      return SliverToBoxAdapter(
        child: Card(
          margin: margin,
          child: ListTile(
            leading: Icon(Icons.auto_awesome_motion, color: theme.colorScheme.primary),
            title: Text(l10n.batchResultsWaitingCount(pending.length), style: theme.textTheme.titleMedium),
            trailing: TextButton(
              onPressed: () => setState(() => _collapsed = false),
              child: Text(l10n.batchResultsReview),
            ),
          ),
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Card(
        margin: margin,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_motion, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l10n.batchResultsWaitingCount(pending.length), style: theme.textTheme.titleMedium)),
                  if (_busy)
                    const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    PopupMenuButton<_BannerAction>(
                      icon: const Icon(Icons.more_vert),
                      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                      onSelected: (action) => unawaited(_onMenu(action)),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _BannerAction.manage,
                          child: _menuRow(Icons.tune, l10n.batchResultsManage),
                        ),
                        PopupMenuItem(
                          value: _BannerAction.openAlbum,
                          child: _menuRow(Icons.photo_album_outlined, l10n.batchResultsOpenAlbum),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem(
                          value: _BannerAction.hide,
                          child: _menuRow(Icons.visibility_off_outlined, l10n.batchResultsNotNow),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  // A share copy is temporary and may be resized for sending, so
                  // overwriting its source with it is never offered here. The
                  // results page keeps the decision for real batch outputs.
                  if (!isBatchSharePath(widget.directory))
                    FilledButton.tonal(onPressed: _busy ? null : _replace, child: Text(l10n.batchResultsReplace)),
                  OutlinedButton(onPressed: _busy ? null : _moveBack, child: Text(l10n.batchResultsMoveBack)),
                  TextButton(
                    onPressed: () => setState(() => _collapsed = true),
                    child: Text(l10n.batchResultsNotNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuRow(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 12),
      Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
    ],
  );
}
