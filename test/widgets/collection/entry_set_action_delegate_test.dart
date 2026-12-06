import 'package:aves/app_mode.dart';
import 'package:aves/widgets/collection/entry_set_action_delegate.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';

/// Batch processing is also a preparation entry: while browsing there is
/// nothing to run, but the editor still manages the preset pool.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  test('batch processing is offered while browsing and hidden in the bin', () {
    final delegate = EntrySetActionDelegate();
    bool visible({required bool isSelecting, required bool isTrash}) => delegate.isVisible(
      EntrySetAction.batchProcess,
      appMode: AppMode.main,
      isSelecting: isSelecting,
      itemCount: 0,
      selectedItemCount: 0,
      isTrash: isTrash,
    );

    expect(visible(isSelecting: false, isTrash: false), isTrue);
    expect(visible(isSelecting: true, isTrash: false), isTrue);
    expect(visible(isSelecting: false, isTrash: true), isFalse);
  });
}
