import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Entry to the recorded results of one output sink.
///
/// The results page is the app's bookkeeping list, so each surface that writes
/// into a sink (copy & share, the wallpaper pad, a custom sink) offers the same
/// row instead of its own list.
class BatchRecordsTile extends StatelessWidget {
  /// The sink whose records open first; null lists every sink.
  final String? sinkId;

  const new({super.key, this.sinkId});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.inbox_outlined),
      title: Text(context.l10n.batchRecordsTitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => BatchResultsPage(initialSinkId: sinkId)),
      ),
    );
  }
}
