import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/tool_album_pins.dart';
import 'package:aves/features/refra_edit/model/refra_edit_paths.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../common.dart';

void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  setUp(() async {
    await setUpServices();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  String defaultAlbum(String relativeRoot) => p.posix.join(androidFileUtils.primaryStorage, relativeRoot);

  Set<String> pinnedAlbums() => settings.pinnedFilters.whereType<StoredAlbumFilter>().map((filter) => filter.album).toSet();

  test('a fresh install pins the three tool folders', () async {
    // `setUpServices` writes an explicit empty list; a fresh install has no key.
    await settings.store.remove(SettingKeys.pinnedFiltersKey);
    await settings.store.remove(SettingKeys.pinnedFiltersFromDefaultsKey);

    expect(pinnedAlbums(), {
      defaultAlbum(batchResultsRelativeRoot),
      defaultAlbum(batchShareRelativeRoot),
      defaultAlbum(refraEditStagingRelativeRoot),
    });
    expect(settings.hasConfiguredPinnedFilters, isFalse);
  });

  test('an explicit pin list replaces the defaults', () async {
    await settings.store.remove(SettingKeys.pinnedFiltersKey);

    settings.pinnedFilters = {};

    expect(settings.pinnedFilters, isEmpty);
    expect(settings.hasConfiguredPinnedFilters, isTrue);
    expect(settings.pinnedFiltersFromDefaults, isTrue, reason: 'the first write materializes the defaults');
  });

  test('unpinning a default folder is not overruled', () async {
    await settings.store.remove(SettingKeys.pinnedFiltersKey);
    final resultsAlbum = defaultAlbum(batchResultsRelativeRoot);
    final kept = settings.pinnedFilters.whereType<StoredAlbumFilter>().where((filter) => filter.album != resultsAlbum).toSet();

    settings.pinnedFilters = kept;

    expect(pinnedAlbums(), isNot(contains(resultsAlbum)));
    expect(settings.hasConfiguredPinnedFilters, isTrue);
    expect(settings.pinnedFiltersFromDefaults, isTrue);
    expect(
      shouldAutoPinResults(hasStoredPins: settings.hasConfiguredPinnedFilters, fromDefaults: settings.pinnedFiltersFromDefaults),
      isFalse,
    );
  });
}
