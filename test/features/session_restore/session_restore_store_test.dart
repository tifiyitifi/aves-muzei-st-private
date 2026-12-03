import 'dart:convert';

import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_page.dart';
import 'package:aves/features/logging/log.dart';
import 'package:aves/features/muzei_wallpaper/view/muzei_wallpaper_page.dart';
import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/session_restore/session_restore_snapshot.dart';
import 'package:aves/features/session_restore/session_restore_store.dart';
import 'package:aves/features/visible_range/view/visible_range_page.dart';
import 'package:aves/model/filters/favourite.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/map/map_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common.dart';

void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SessionRestoreSnapshot', () {
    test('round-trips the route and its filters', () {
      final snapshot = SessionRestoreSnapshot(
        routeName: CollectionPage.routeName,
        filtersJson: [
          MimeFilter.image.toJsonString(),
          FavouriteFilter.instance.toJsonString(),
        ],
      );

      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.routeName, CollectionPage.routeName);
      expect(decoded.filters, {MimeFilter.image, FavouriteFilter.instance});
      expect(decoded.isValid, isTrue);
    });

    test('skips a stored filter it cannot parse', () {
      final raw = jsonEncode({
        'route': CollectionPage.routeName,
        'filters': ['not-a-filter', FavouriteFilter.instance.toJsonString()],
      });

      final decoded = SessionRestoreSnapshot.tryFromJsonString(raw);
      expect(decoded, isNotNull);
      expect(decoded!.filters, {FavouriteFilter.instance});
      expect(decoded.isValid, isTrue);
    });

    test('rejects a route the app cannot reopen', () {
      final snapshot = SessionRestoreSnapshot(
        routeName: '/not-restorable',
        filtersJson: [MimeFilter.image.toJsonString()],
      );

      expect(SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString()), isNull);
    });

    test('tolerates malformed or empty input', () {
      expect(SessionRestoreSnapshot.tryFromJsonString(null), isNull);
      expect(SessionRestoreSnapshot.tryFromJsonString(''), isNull);
      expect(SessionRestoreSnapshot.tryFromJsonString('{'), isNull);
      expect(SessionRestoreSnapshot.tryFromJsonString('{"route": 42}'), isNull);
    });

    test('accepts a page without filters', () {
      const snapshot = SessionRestoreSnapshot(routeName: MapPage.routeName);
      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded?.routeName, MapPage.routeName);
      expect(decoded?.filters, isEmpty);
    });

    test('round-trips the page a pushed page was opened from', () {
      final snapshot = SessionRestoreSnapshot(
        routeName: MuzeiWallpaperPage.routeName,
        baseRouteName: CollectionPage.routeName,
        baseFiltersJson: [FavouriteFilter.instance.toJsonString()],
      );

      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.routeName, MuzeiWallpaperPage.routeName);
      expect(decoded.baseRouteName, CollectionPage.routeName);
      expect(decoded.baseFilters, {FavouriteFilter.instance});
      expect(decoded.isValid, isTrue);
    });

    test('reads a snapshot saved before the base page existed', () {
      // This is what an upgraded install still has on disk.
      final decoded = SessionRestoreSnapshot.tryFromJsonString('{"route":"${MuzeiWallpaperPage.routeName}"}');

      expect(decoded, isNotNull);
      expect(decoded!.routeName, MuzeiWallpaperPage.routeName);
      expect(decoded.baseRouteName, isNull);
      expect(decoded.isValid, isTrue);
    });

    test('round-trips the save time', () {
      final savedAt = DateTime.utc(2026, 12, 3, 10, 30).millisecondsSinceEpoch;
      final snapshot = SessionRestoreSnapshot(
        routeName: CollectionPage.routeName,
        savedAtMillis: savedAt,
      );

      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded?.savedAtMillis, savedAt);
    });

    test('accepts a snapshot without a save time', () {
      final decoded = SessionRestoreSnapshot.tryFromJsonString('{"route":"${CollectionPage.routeName}"}');
      expect(decoded, isNotNull);
      expect(decoded!.savedAtMillis, isNull);
      expect(decoded.isFresh(DateTime.utc(2026, 12, 3), const Duration(minutes: 30)), isTrue);
    });

    test('ignores a malformed save time instead of rejecting the page', () {
      final decoded = SessionRestoreSnapshot.tryFromJsonString('{"route":"${CollectionPage.routeName}","savedAt":"yesterday"}');
      expect(decoded, isNotNull);
      expect(decoded!.savedAtMillis, isNull);
    });

    test('treats the window boundary as stale and just-inside as fresh', () {
      final now = DateTime.utc(2026, 12, 3, 12);
      const window = Duration(minutes: 30);
      final exactly = now.subtract(window).millisecondsSinceEpoch;
      final inside = now.subtract(const Duration(minutes: 29, seconds: 59)).millisecondsSinceEpoch;

      expect(SessionRestoreSnapshot(routeName: CollectionPage.routeName, savedAtMillis: exactly).isFresh(now, window), isFalse);
      expect(SessionRestoreSnapshot(routeName: CollectionPage.routeName, savedAtMillis: inside).isFresh(now, window), isTrue);
    });

    test('never keeps every snapshot regardless of age', () {
      final old = DateTime.utc(2020).millisecondsSinceEpoch;
      final snapshot = SessionRestoreSnapshot(routeName: CollectionPage.routeName, savedAtMillis: old);
      expect(snapshot.isFresh(DateTime.utc(2026, 12, 3), null), isTrue);
    });

    test('drops an unusable base but keeps the page', () {
      final decoded = SessionRestoreSnapshot.tryFromJsonString(
        '{"route":"${MuzeiWallpaperPage.routeName}","baseRoute":"/not-restorable","baseFilters":["bad"]}',
      );

      expect(decoded, isNotNull);
      expect(decoded!.routeName, MuzeiWallpaperPage.routeName);
      expect(decoded.baseRouteName, isNull);
      expect(decoded.baseFilters, isEmpty);
      expect(decoded.isValid, isTrue);
    });

    test('drops a base pointing at the page itself', () {
      final decoded = SessionRestoreSnapshot.tryFromJsonString(
        '{"route":"${MuzeiWallpaperPage.routeName}","baseRoute":"${MuzeiWallpaperPage.routeName}"}',
      );

      expect(decoded?.baseRouteName, isNull);
      expect(decoded?.isValid, isTrue);
    });

    test('drops a base saved under a page that is not pushed', () {
      final decoded = SessionRestoreSnapshot.tryFromJsonString(
        '{"route":"${CollectionPage.routeName}","baseRoute":"${MapPage.routeName}"}',
      );

      expect(decoded, isNotNull);
      expect(decoded!.routeName, CollectionPage.routeName);
      expect(decoded.baseRouteName, isNull);
      expect(decoded.isValid, isTrue);
    });

    test('considers a base saved under a page that is not pushed invalid', () {
      const snapshot = SessionRestoreSnapshot(routeName: CollectionPage.routeName, baseRouteName: MapPage.routeName);

      expect(snapshot.isValid, isFalse);
    });

    test('round-trips the shared entry sub-page', () {
      const snapshot = SessionRestoreSnapshot(routeName: VisibleRangePage.routeName, rangeWallpaper: true);

      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.routeName, VisibleRangePage.routeName);
      expect(decoded.rangeWallpaper, isTrue);
      expect(decoded.isValid, isTrue);
    });

    test('keeps the sub-page flag off every other route', () {
      // The flag only means something behind the shared entry: a snapshot written
      // by a newer build, or edited by hand, must not turn another page into the
      // wallpaper one.
      final decoded = SessionRestoreSnapshot.tryFromJsonString('{"route":"${CollectionPage.routeName}","rangeWallpaper":true}');

      expect(decoded?.rangeWallpaper, isFalse);
    });

    test('round-trips the wallpaper page over the page it was opened from', () {
      const snapshot = SessionRestoreSnapshot(
        routeName: GroupedWallpaperPage.routeName,
        baseRouteName: VisibleRangePage.routeName,
      );

      final decoded = SessionRestoreSnapshot.tryFromJsonString(snapshot.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.routeName, GroupedWallpaperPage.routeName);
      expect(decoded.baseRouteName, VisibleRangePage.routeName);
      expect(decoded.isValid, isTrue);
    });
  });

  group('SessionRestoreStore', () {
    late SessionRestoreStore store;

    setUp(() {
      store = SessionRestoreStore();
    });

    test('saves, loads and clears the snapshot', () async {
      final snapshot = SessionRestoreSnapshot(
        routeName: CollectionPage.routeName,
        filtersJson: [FavouriteFilter.instance.toJsonString()],
      );

      await store.save(snapshot);
      final loaded = await store.load();
      expect(loaded?.routeName, CollectionPage.routeName);
      expect(loaded?.filters, {FavouriteFilter.instance});

      await store.clear();
      expect(await store.load(), isNull);
    });

    test('does not persist an invalid route', () async {
      await store.save(const SessionRestoreSnapshot(routeName: '/not-restorable'));
      expect(await store.load(), isNull);
    });

    test('does not persist a base saved under a page that is not pushed', () async {
      await store.save(const SessionRestoreSnapshot(routeName: CollectionPage.routeName, baseRouteName: MapPage.routeName));
      expect(await store.load(), isNull);
    });

    test('reports a malformed snapshot on the session channel', () async {
      SharedPreferences.setMockInitialValues({SessionRestoreStore.snapshotKey: '{'});
      final keys = <String>[];
      Log.init(sink: (key, level, message, error, stackTrace) => keys.add(key));
      Log.setEnabled(sessionRestoreLogKey, true);
      try {
        expect(await store.load(), isNull);
        expect(keys, contains(sessionRestoreLogKey));
      } finally {
        Log.init();
      }
    });
  });

  group('store failures', () {
    // A platform store that cannot be opened must not fail the app start: the
    // snapshot is a convenience, so every path reports or swallows and moves on.
    SessionRestoreStore broken() => SessionRestoreStore(prefsProvider: () async => throw StateError('no preferences'));

    test('a store that cannot read reports no snapshot', () async {
      expect(await broken().load(), isNull);
    });

    test('a store that cannot write still completes', () async {
      await expectLater(
        broken().save(const SessionRestoreSnapshot(routeName: CollectionPage.routeName)),
        completes,
      );
    });

    test('a store that cannot clear still completes', () async {
      await expectLater(broken().clear(), completes);
    });
  });
}
