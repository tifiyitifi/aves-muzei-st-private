import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Opens a batch output folder as a normal collection, newest first.
///
/// The results page is the app's bookkeeping list; the album is what the user
/// browses, shares and selects from. Keeping the navigation here gives the
/// results page, the settings pages and the results banner one owner.
Future<void> openBatchResultsAlbum(BuildContext context, {BatchResultsService service = batchResultsService, String? directory}) async {
  final source = context.read<CollectionSource>();
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: CollectionPage.routeName),
      builder: (_) => CollectionPage(
        source: source,
        filters: {StoredAlbumFilter(directory ?? service.resultsDirectory, null)},
      ),
    ),
  );
}
