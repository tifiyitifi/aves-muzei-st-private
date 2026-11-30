import 'package:aves/features/search_filters/model/range_assist_filter.dart';
import 'package:aves/features/search_filters/model/relative_time_filter.dart';
import 'package:aves/features/visible_range/data/default_presets.dart';
import 'package:aves/model/filters/container/set_or.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The bundled preset document: tolerant parsing, section kinds, device paths
/// and a sanity check on the shipped list.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  List<String> standardAlbums(String standard) => switch (standard) {
        'camera' => ['/standard/DCIM/Camera'],
        'camera_100andro' => ['/standard/DCIM/100ANDRO'],
        'camera_any' => ['/standard/DCIM/Camera', '/standard/DCIM/100ANDRO'],
        'screenshots_dcim' => ['/standard/DCIM/Screenshots'],
        'screenshots_pictures' => ['/standard/Pictures/Screenshots'],
        'pictures' => ['/standard/Pictures'],
        _ => ['/standard/$standard'],
      };

  test('parses valid presets and skips malformed entries', () {
    final definitions = parseVisibleRangePresetBundle('''
      {
        "version": 2,
        "presets": [
          {"id": "a", "kind": "base", "nameKey": "visibleRangePresetImage", "filters": [{"type": "mime", "mime": "image/*"}]},
          {"id": "", "nameKey": "x", "filters": []},
          {"nameKey": "x", "filters": []},
          {"id": "b", "kind": "restriction", "nameKey": "x", "filters": [{"type": "unknown-type"}]},
          {"id": "c", "kind": "nonsense", "nameKey": "x", "filters": [{"type": "favourite"}]}
        ]
      }
    ''');

    expect(definitions.map((d) => d.id), ['a', 'c']);
    expect(definitions.first.filters, {MimeFilter.image});
    expect(definitions.first.kind, VisibleRangePresetKind.base);
    // An unknown kind falls back to base rather than hiding the candidate.
    expect(definitions.last.kind, VisibleRangePresetKind.base);
  });

  test('a document without a preset list yields nothing', () {
    expect(parseVisibleRangePresetBundle('{"version": 2}'), isEmpty);
    expect(parseVisibleRangePresetBundle('not json at all'), isEmpty);
  });

  test('a standard directory is resolved instead of hardcoded', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {"id": "camera", "kind": "base", "nameKey": "visibleRangePresetCamera", "filters": [{"type": "path", "standard": "dcim"}]}
        ]
      }
      ''',
      standardPath: (standard) => '/storage/emulated/0/${standard.toUpperCase()}',
    );
    expect(definitions.single.filters.single, PathFilter('/storage/emulated/0/DCIM'));
  });

  test('an unresolvable standard directory skips the candidate', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {"id": "camera", "nameKey": "visibleRangePresetCamera", "filters": [{"type": "path", "standard": "dcim"}]},
          {"id": "image", "nameKey": "visibleRangePresetImage", "filters": [{"type": "mime", "mime": "image/*"}]}
        ]
      }
      ''',
      standardPath: (_) => null,
    );
    // A preset without a usable filter would match everything; it is dropped.
    expect(definitions.map((d) => d.id), ['image']);
  });

  test('a standard album resolves to an album filter, never a hardcoded path', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {"id": "camera", "kind": "base", "nameKey": "visibleRangePresetCameraAlbum", "filters": [{"type": "album", "standard": "camera"}]}
        ]
      }
      ''',
      standardAlbums: (standard) => ['/standard/DCIM/$standard'],
    );
    expect(definitions.single.filters.single, StoredAlbumFilter('/standard/DCIM/camera', null));
    expect(definitions.single.effectiveSources.single.single, StoredAlbumFilter('/standard/DCIM/camera', null));
  });

  test('several paths of one standard album become one OR condition', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {"id": "screenshots", "kind": "base", "nameKey": "visibleRangePresetScreenshots", "filters": [{"type": "album", "standard": "screenshots"}]}
        ]
      }
      ''',
      standardAlbums: (_) => ['/standard/DCIM/Screenshots', '/standard/Pictures/Screenshots'],
    );
    final filter = definitions.single.filters.single;
    expect(filter, isA<SetOrFilter>());
    expect((filter as SetOrFilter).innerFilters, {
      StoredAlbumFilter('/standard/DCIM/Screenshots', null),
      StoredAlbumFilter('/standard/Pictures/Screenshots', null),
    });
  });

  test('a base entry can declare several OR-ed sources', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {
            "id": "cameraAlbum",
            "kind": "base",
            "nameKey": "visibleRangePresetCameraAlbum",
            "sources": [
              [{"type": "album", "standard": "camera"}],
              [{"type": "album", "standard": "100andro"}]
            ]
          }
        ]
      }
      ''',
      standardAlbums: (standard) => ['/standard/DCIM/$standard'],
    );
    expect(definitions.single.effectiveSources, [
      {StoredAlbumFilter('/standard/DCIM/camera', null)},
      {StoredAlbumFilter('/standard/DCIM/100andro', null)},
    ]);
  });

  test('an unresolved standard skips the whole source, not just that filter', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {
            "id": "cameraRecent",
            "kind": "base",
            "nameKey": "visibleRangePresetCameraRecent6h",
            "filters": [
              {"type": "album", "standard": "camera"},
              {"type": "relative_time", "span": "6h"}
            ]
          }
        ]
      }
      ''',
      standardAlbums: (_) => const [],
    );
    // Dropping only the album would widen the group to every recent entry.
    expect(definitions, isEmpty);
  });

  test('an unresolved standard album skips the candidate', () {
    final definitions = parseVisibleRangePresetBundle(
      '''
      {
        "presets": [
          {"id": "camera", "nameKey": "visibleRangePresetCameraAlbum", "filters": [{"type": "album", "standard": "camera"}]},
          {"id": "image", "nameKey": "visibleRangePresetImage", "filters": [{"type": "mime", "mime": "image/*"}]}
        ]
      }
      ''',
      standardAlbums: (_) => const [],
    );
    expect(definitions.map((definition) => definition.id), ['image']);
  });

  test('the reference groups ship disabled, the browsing groups enabled', () async {
    final definitions = await loadVisibleRangePresetDefinitions(standardPath: (standard) => '/standard/$standard', standardAlbums: standardAlbums);
    final byId = {for (final definition in definitions) definition.id: definition};
    for (final id in ['builtin.panorama', 'builtin.raw', 'builtin.motionPhoto']) {
      expect(byId[id]!.enabled, isFalse, reason: id);
    }
    expect(byId['builtin.cameraAlbum']!.effectiveSources, hasLength(2));
    expect(byId['builtin.screenshots']!.effectiveSources, hasLength(2));
  });

  test('the shipped bundle keeps the curated group order', () async {
    final definitions = await loadVisibleRangePresetDefinitions(standardPath: (standard) => '/standard/$standard', standardAlbums: standardAlbums);
    List<String> idsOf(VisibleRangePresetKind kind) => definitions.where((definition) => definition.kind == kind).map((definition) => definition.id).toList();

    expect(idsOf(VisibleRangePresetKind.base), [
      'builtin.image',
      'builtin.video',
      'builtin.camera',
      'builtin.cameraAlbum',
      'builtin.screenshots',
      'builtin.pictures',
      'builtin.picturesAlbum',
      'builtin.animated',
      'builtin.cameraRecent6h',
      'builtin.favourite',
      'builtin.portrait',
      'builtin.notPortrait',
      'builtin.landscape',
      'builtin.notLandscape',
      // Reference groups: seeded but not shown until the user enables them.
      'builtin.panorama',
      'builtin.raw',
      'builtin.motionPhoto',
    ]);

    expect(idsOf(VisibleRangePresetKind.restriction), [
      'builtin.restriction.image',
      'builtin.restriction.video',
      'builtin.restriction.portrait',
      'builtin.restriction.notPortrait',
      'builtin.restriction.landscape',
      'builtin.restriction.notLandscape',
      'builtin.restriction.recent6h',
      'builtin.restriction.recent24h',
      'builtin.restriction.recent7d',
      'builtin.restriction.size5',
      'builtin.restriction.size20',
      'builtin.restriction.sizeOver20',
      'builtin.restriction.favourite',
    ], reason: 'the basics come first and every shape is followed by its negation');

    expect(idsOf(VisibleRangePresetKind.supplement), [
      'builtin.supplement.image',
      'builtin.supplement.video',
      'builtin.supplement.animated',
      'builtin.supplement.camera',
      'builtin.supplement.pictures',
      'builtin.supplement.favourite',
      'builtin.supplement.recent6h',
      'builtin.supplement.recent24h',
      'builtin.supplement.recent7d',
    ]);
  });

  test('the shipped time presets are 6h, 24h and 7d only', () async {
    final definitions = await loadVisibleRangePresetDefinitions(standardPath: (standard) => '/standard/$standard', standardAlbums: standardAlbums);
    final spans = {
      for (final definition in definitions)
        for (final filter in definition.filters)
          if (filter is RelativeTimeFilter) filter.span.token,
    };
    expect(spans, {'6h', '24h', '7d'});
  });

  test('the shipped size restrictions use the requested bounds', () async {
    final definitions = await loadVisibleRangePresetDefinitions(standardPath: (standard) => '/standard/$standard', standardAlbums: standardAlbums);
    final byId = {for (final definition in definitions) definition.id: definition};
    RangeAssistFilter bounds(String id) => byId[id]!.filters.whereType<RangeAssistFilter>().single;

    expect(bounds('builtin.restriction.size5').max, 5 << 20);
    expect(bounds('builtin.restriction.size5').min, isNull);
    expect(bounds('builtin.restriction.size20').max, 20 << 20);
    expect(bounds('builtin.restriction.sizeOver20').min, 20 << 20);
    expect(bounds('builtin.restriction.sizeOver20').minInclusive, isFalse);
  });

  test('the shipped bundle parses with unique ids, sections and decodable filters', () async {
    final definitions = await loadVisibleRangePresetDefinitions(standardPath: (standard) => '/standard/$standard', standardAlbums: standardAlbums);
    expect(definitions, isNotEmpty);
    expect(definitions.map((d) => d.id).toSet(), hasLength(definitions.length));
    expect(definitions.map((d) => d.kind).toSet(), VisibleRangePresetKind.values.toSet());
    for (final definition in definitions) {
      expect(definition.nameKey, startsWith('visibleRangePreset'));
      expect(definition.filters, isNotEmpty, reason: definition.id);
      for (final filter in definition.filters) {
        expect(filter, isA<CollectionFilter>());
      }
    }
  });
}
