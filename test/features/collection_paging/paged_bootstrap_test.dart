import 'package:aves/features/collection_paging/lens/paged_bootstrap.dart';
import 'package:aves/model/source/media_store_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';

/// The bootstrap must not leave the source permanently "paused": the bridge
/// reads that flag as a media operation in progress and defers every store
/// change forever.
void main() {
  setUpAll(setUpAllServices);
  tearDownAll(tearDownAllServices);

  test('bootstrap leaves media-store monitoring on', () async {
    final source = MediaStoreSource()..canAnalyze = false;

    await PagedBootstrap.ensure(source);

    expect(source.canRefresh, isTrue);
  });
}
