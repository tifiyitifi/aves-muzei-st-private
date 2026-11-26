import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/view/batch_progress_dialog.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';

/// The progress dialog is the only feedback a batch run has, so it must not
/// outlive the job: a run that finished while the user was not looking used to
/// leave a modal blocking the app until it was tapped away.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  late _FakeBatchService service;
  late BatchRunController controller;

  setUp(() {
    service = _FakeBatchService();
    controller = BatchRunController(service: service, recorder: _NoopRecorder());
  });

  tearDown(() async {
    controller.dispose();
    await service.close();
  });

  Future<void> openDialog(WidgetTester tester) async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);
    await tester.pumpWidget(_host());
    unawaited(
      _showProgressDialog(
        context: tester.element(find.byType(Scaffold)),
        controller: controller,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  testWidgets('the dialog closes by itself when the job is done', (tester) async {
    await openDialog(tester);

    service.emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.state, BatchRunState.done);
  });

  testWidgets('cancel reaches the job and the dialog stays until the job reports it', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pump();

    // Cancellation is a request: the native side decides when the run is over,
    // so the dialog must not vanish on the tap alone.
    expect(service.cancelledJobIds, [service.job!.jobId]);
    expect(find.byType(AlertDialog), findsOneWidget);

    service.emit(const BatchEvent(type: BatchEventType.jobDone, done: 0, cancelled: true));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.state, BatchRunState.cancelled);
  });

  testWidgets('a stream error also closes the dialog', (tester) async {
    await openDialog(tester);

    service.emitError(StateError('channel closed'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.state, BatchRunState.failed);
  });
}

Widget _host() => const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SizedBox.expand()),
    );

/// Mirrors the production call site: the dialog is modal and not dismissible.
Future<void> _showProgressDialog({required BuildContext context, required BatchRunController controller}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BatchProgressDialog(controller: controller),
  );
}

AvesEntry _entry(int id, String name) {
  return AvesEntry(
    id: id,
    uri: 'content://media/$id',
    path: '/storage/emulated/0/DCIM/Camera/$name',
    contentId: id,
    pageId: null,
    sourceMimeType: 'image/jpeg',
    width: 10,
    height: 20,
    sourceRotationDegrees: 0,
    sizeBytes: 5,
    sourceTitle: name,
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );
}

class _FakeBatchService extends Fake implements BatchService {
  final StreamController<BatchEvent> _events = StreamController<BatchEvent>(sync: true);
  final List<String> cancelledJobIds = [];

  BatchJob? job;

  @override
  Stream<BatchEvent> run(BatchJob job) {
    this.job = job;
    return _events.stream;
  }

  void emit(BatchEvent event) => _events.add(event);

  void emitError(Object error) => _events.addError(error);

  Future<void> close() async {
    // A single-subscription controller only finishes once a listener consumes
    // the done event; a dialog test that never ran a job would wait forever.
    if (!_events.hasListener) {
      unawaited(_events.close());
      return;
    }
    await _events.close();
  }

  @override
  Future<void> cancel(String jobId) async {
    cancelledJobIds.add(jobId);
  }
}

class _NoopRecorder extends Fake implements BatchResultRecorder {
  @override
  Future<void> record(BatchRecordedItem item) async {}
}
