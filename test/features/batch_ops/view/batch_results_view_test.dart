import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/view/batch_results_banner.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/drift_local_media_db.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/model/db/db.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/media_fetch_service.dart';
import 'package:aves/widgets/common/thumbnail/image.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

/// The results surfaces only ever act on rows the app recorded, and never offer
/// to delete the file: deleting is the album's job, not a batch decision.
///
/// Every database call stays inside the test body: the in-memory connection is
/// opened in the same zone that writes to it, which is what keeps Drift's locks
/// out of a zone mismatch under the widget tester's fake async.
void main() {
  late AppDatabase db;
  late AppDatabaseProvider provider;
  late DriftLocalMediaDb mediaDb;
  late _FakeMediaFetch fetch;
  late BatchResultsService service;

  setUpAll(() async {
    await setUpAllServices();
    ensureSqlite3Loaded();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    provider = AppDatabaseProvider(injected: db);
    mediaDb = DriftLocalMediaDb(database: db);
    fetch = _FakeMediaFetch();
    service = BatchResultsService(
      provider: provider,
      native: _FakeBatchService(),
      db: mediaDb,
      fetch: fetch,
    );
    getIt.registerSingleton<AppDatabaseProvider>(provider);
    // The results page looks its thumbnails up through the app-wide entry table.
    await getIt.unregister<LocalMediaDb>();
    getIt.registerSingleton<LocalMediaDb>(mediaDb);
  });

  tearDown(() async {
    await getIt.unregister<AppDatabaseProvider>();
  });

  Future<void> seedPendingResult() async {
    await mediaDb.init();
    await (await service.store()).insertResult(
      BatchResult(
        id: 'job-0',
        jobId: 'job',
        sourceEntryId: 1,
        sourceUri: 'content://media/1',
        sourcePath: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg',
        sourceDirectory: '/storage/emulated/0/DCIM/Camera',
        sourceName: 'IMG_0001.jpg',
        resultUri: 'content://media/200',
        resultPath: '/storage/emulated/0/Pictures/aves_batch_results/IMG_0001.jpg',
        resultFileName: 'IMG_0001.jpg',
        resultMimeType: 'image/jpeg',
        resultSizeBytes: 100,
        actionsJson: '[]',
        createdAt: DateTime(2026),
        status: BatchResultStatus.pending,
      ),
    );
    // The scanner has the file, so the row is not mistaken for a missing result.
    fetch.entries['content://media/200'] = _entry(200, 'content://media/200', '/storage/emulated/0/Pictures/aves_batch_results/IMG_0001.jpg')..sizeBytes = 100;
  }

  Widget wrap(Widget child) => ChangeNotifierProvider<Settings>.value(
        value: settings,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      );

  Future<void> seedShareResult() async {
    await mediaDb.init();
    await (await service.store()).insertResult(
      BatchResult(
        id: 'job-1',
        jobId: 'job',
        sourceEntryId: 1,
        sourceUri: 'content://media/1',
        sourcePath: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg',
        sourceDirectory: '/storage/emulated/0/DCIM/Camera',
        sourceName: 'IMG_0001.jpg',
        resultUri: 'content://media/201',
        resultPath: '/storage/emulated/0/Pictures/aves_copied_to_share/IMG_0001_20260101.jpg',
        resultFileName: 'IMG_0001_20260101.jpg',
        resultMimeType: 'image/jpeg',
        resultSizeBytes: 100,
        actionsJson: '[]',
        createdAt: DateTime(2026),
        status: BatchResultStatus.pending,
      ),
    );
    fetch.entries['content://media/201'] = _entry(201, 'content://media/201', '/storage/emulated/0/Pictures/aves_copied_to_share/IMG_0001_20260101.jpg')..sizeBytes = 100;
  }

  testWidgets('a share copy row shows a thumbnail', (tester) async {
    await seedShareResult();
    await tester.pumpWidget(wrap(BatchResultsPage(service: service)));
    await tester.pumpAndSettle();

    expect(find.byType(ThumbnailImage), findsOneWidget);
    expect(find.byIcon(Icons.broken_image_outlined), findsNothing);
  });

  testWidgets('the sink chips scope the list to one output', (tester) async {
    await seedPendingResult();
    await seedShareResult();
    await tester.pumpWidget(wrap(BatchResultsPage(service: service)));
    await tester.pumpAndSettle();

    expect(find.text('All (2)'), findsOneWidget);
    expect(find.text('Batch results (1)'), findsOneWidget);
    expect(find.text('Share copy (1)'), findsOneWidget);
    expect(find.text('IMG_0001.jpg'), findsOneWidget);
    expect(find.text('IMG_0001_20260101.jpg'), findsOneWidget);

    await tester.tap(find.text('Share copy (1)'));
    await tester.pumpAndSettle();

    expect(find.text('IMG_0001_20260101.jpg'), findsOneWidget);
    expect(find.text('IMG_0001.jpg'), findsNothing);
  });

  testWidgets('opens on the sink the entry point names', (tester) async {
    await seedPendingResult();
    await seedShareResult();
    await tester.pumpWidget(wrap(BatchResultsPage(service: service, initialSinkId: BatchSink.shareId)));
    await tester.pumpAndSettle();

    expect(find.text('IMG_0001_20260101.jpg'), findsOneWidget);
    expect(find.text('IMG_0001.jpg'), findsNothing);
  });

  testWidgets('each output album banner only counts its own rows', (tester) async {
    await seedPendingResult();
    await seedShareResult();

    await tester.pumpWidget(wrap(CustomScrollView(slivers: [BatchResultsBannerSliver(directory: '/storage/emulated/0/Pictures/aves_copied_to_share', service: service)])));
    await tester.pumpAndSettle();
    expect(find.text('1 result waiting'), findsOneWidget);

    await tester.pumpWidget(wrap(CustomScrollView(slivers: [BatchResultsBannerSliver(directory: '/storage/emulated/0/Pictures/aves_batch_results', service: service)])));
    await tester.pumpAndSettle();
    expect(find.text('1 result waiting'), findsOneWidget);
    expect(find.text('2 results waiting'), findsNothing);
  });

  testWidgets('the share folder banner does not offer replace original', (tester) async {
    await seedShareResult();
    await tester.pumpWidget(wrap(CustomScrollView(slivers: [BatchResultsBannerSliver(directory: '/storage/emulated/0/Pictures/aves_copied_to_share', service: service)])));
    await tester.pumpAndSettle();

    // A share copy is temporary and may be resized, so overwriting its source
    // with it is never a decision this banner offers.
    expect(find.text('1 result waiting'), findsOneWidget);
    expect(find.text('Replace original'), findsNothing);
    expect(find.text('Move to source folder'), findsOneWidget);
  });

  testWidgets('not now collapses the banner and keeps the rows pending', (tester) async {
    await seedPendingResult();
    await tester.pumpWidget(wrap(CustomScrollView(slivers: [BatchResultsBannerSliver(directory: '/storage/emulated/0/Pictures/aves_batch_results', service: service)])));
    await tester.pumpAndSettle();

    expect(find.text('1 result waiting'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    // Hiding is not a decision: nothing was applied, the row is still there and
    // the reminder stays one tap away instead of disappearing.
    expect(find.text('1 result waiting'), findsOneWidget);
    expect(find.text('Replace original'), findsNothing);
    expect(find.text('Review'), findsOneWidget);
    expect(await (await service.store()).getPending(), hasLength(1));

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Replace original'), findsOneWidget);
  });

  testWidgets('the banner menu opens the results album', (tester) async {
    await seedPendingResult();
    await tester.pumpWidget(wrap(CustomScrollView(slivers: [BatchResultsBannerSliver(directory: '/storage/emulated/0/Pictures/aves_batch_results', service: service)])));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Open results album'), findsOneWidget);
  });

  testWidgets('the menu opens the results album', (tester) async {
    await seedPendingResult();
    await tester.pumpWidget(wrap(BatchResultsPage(service: service)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Open results album'), findsOneWidget);
  });

  testWidgets('the menu offers no delete action', (tester) async {
    await seedPendingResult();
    await tester.pumpWidget(wrap(BatchResultsPage(service: service)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('Replace original'), findsOneWidget);
    expect(find.text('Move to source folder'), findsOneWidget);
    expect(find.text('Open results album'), findsOneWidget);
    expect(find.text('DELETE'), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });
}

AvesEntry _entry(int id, String uri, String path) {
  return AvesEntry(
    id: id,
    uri: uri,
    path: path,
    contentId: id,
    pageId: null,
    mimeType: 'image/jpeg',
    width: 10,
    height: 20,
    rotationDegrees: 0,
    sizeBytes: 5,
    sourceTitle: '$id',
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );
}

class _FakeMediaFetch extends Fake implements MediaFetchService {
  final Map<String, AvesEntry> entries = {};

  @override
  Future<AvesEntry?> getEntry(String uri, String? mimeType, {bool allowUnsized = false}) async => entries[uri];
}

class _FakeBatchService extends Fake implements BatchService {
  @override
  Stream<BatchEvent> run(BatchJob job) => const Stream.empty();

  @override
  Future<void> cancel(String jobId) async {}
}
