import 'dart:convert';
import 'dart:io';

import 'package:aves/model/filters/container/set_or.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:flutter/services.dart';

/// Which section a built-in candidate belongs to.
///
/// Base candidates are exclusive (picking one replaces the base); restrictions
/// are AND-ed and supplements OR-ed. The asset declares the section so the page
/// can show every default in place instead of inventing rules for it.
enum VisibleRangePresetKind {
  base,
  restriction,
  supplement;

  static VisibleRangePresetKind parse(Object? value) {
    for (final kind in values) {
      if (kind.name == value) return kind;
    }
    return base;
  }
}

/// A built-in candidate as declared in `assets/visible_range_presets.json`.
///
/// A base entry normally carries one filter set. Its optional `sources` list
/// declares several OR-ed source rules, which is how one group can hold two
/// album variants (Camera and 100ANDRO) without turning them into a conjunction.
/// When `sources` is absent, the flat `filters` list is the single source.
class VisibleRangePresetDefinition {
  final String id;

  /// ARB key; built-in names are always localized, never hardcoded.
  final String nameKey;
  final VisibleRangePresetKind kind;

  /// The flat filter set: the single source of a base, or the rule's filters for
  /// a restriction/supplement.
  final Set<CollectionFilter> filters;

  /// OR-ed source rules of a base entry. Empty for restrictions and supplements.
  final List<Set<CollectionFilter>> sources;

  /// Whether a seeded group starts enabled. The three reference groups
  /// (panorama, RAW, motion photo) ship disabled so the management page has a
  /// visible example without cluttering the browsing page.
  final bool enabled;

  const new({
    required this.id,
    required this.nameKey,
    this.kind = VisibleRangePresetKind.base,
    this.filters = const {},
    this.sources = const [],
    this.enabled = true,
  });

  /// The source rules a base entry seeds. A legacy entry with only `filters`
  /// keeps its one-source meaning.
  List<Set<CollectionFilter>> get effectiveSources {
    if (sources.isNotEmpty) return sources;
    return filters.isEmpty ? const [] : [filters];
  }
}

/// Resolves a device-specific standard directory (`dcim`, `pictures`, ...).
///
/// The asset cannot contain an absolute path: the primary storage differs
/// between devices and users. A null result means the path is not known yet, and
/// the candidate is skipped rather than saved with a wrong path.
typedef StandardPathResolver = String? Function(String standard);

/// Resolves a standard album token to the directories that currently exist.
///
/// The gallery defaults are seeded, so the absolute paths are snapshotted here
/// like a standard path. Tokens that name a folder family (`camera`,
/// `screenshots`) return every existing variant; the parser turns several paths
/// into one `SetOrFilter`, keeping each rule's filters conjunctive.
typedef StandardAlbumResolver = List<String> Function(String standard);

/// Parses the bundled preset document.
///
/// Malformed entries are skipped rather than aborting the whole bundle: a single
/// unknown filter type added by a future build must not remove every default.
List<VisibleRangePresetDefinition> parseVisibleRangePresetBundle(
  String source, {
  StandardPathResolver? standardPath,
  StandardAlbumResolver? standardAlbums,
}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } catch (_) {
    return const [];
  }
  if (decoded is! Map) return const [];
  final presets = decoded['presets'];
  if (presets is! List) return const [];

  final resolveStandardPath = standardPath ?? _defaultStandardPath;
  final resolveStandardAlbums = standardAlbums ?? defaultStandardAlbumPaths;
  final result = <VisibleRangePresetDefinition>[];
  for (final entry in presets) {
    if (entry is! Map) continue;
    final id = entry['id'];
    final nameKey = entry['nameKey'];
    if (id is! String || id.isEmpty || nameKey is! String || nameKey.isEmpty) continue;

    final kind = VisibleRangePresetKind.parse(entry['kind']);
    final sources = <Set<CollectionFilter>>[];
    if (kind == VisibleRangePresetKind.base) {
      final rawSources = entry['sources'];
      if (rawSources is List) {
        for (final rawSource in rawSources) {
          final filters = _parseFilters(
            rawSource,
            standardPath: resolveStandardPath,
            standardAlbums: resolveStandardAlbums,
          );
          if (filters != null && filters.isNotEmpty) sources.add(filters);
        }
      } else {
        final filters = _parseFilters(
          entry['filters'],
          standardPath: resolveStandardPath,
          standardAlbums: resolveStandardAlbums,
        );
        if (filters != null && filters.isNotEmpty) sources.add(filters);
      }
      // A default without a usable source would render as an empty tile and,
      // when selected, match everything; skip it instead.
      if (sources.isEmpty) continue;
    } else {
      final filters = _parseFilters(
        entry['filters'],
        standardPath: resolveStandardPath,
        standardAlbums: resolveStandardAlbums,
      );
      if (filters == null || filters.isEmpty) continue;
      sources.add(filters);
    }

    result.add(
      VisibleRangePresetDefinition(
        id: id,
        nameKey: nameKey,
        kind: kind,
        // The flat set stays the union of the source filters: labels and the
        // legacy single-source path keep reading it.
        filters: sources.expand((source) => source).toSet(),
        sources: kind == VisibleRangePresetKind.base ? sources : const [],
        enabled: entry['enabled'] != false,
      ),
    );
  }
  return result;
}

/// Parses one source's filter list. Null means a standard directory could not
/// be resolved, so the whole source is dropped instead of degrading to its
/// remaining filters (a camera-only preset must never become "everything recent").
Set<CollectionFilter>? _parseFilters(
  Object? rawList, {
  required StandardPathResolver standardPath,
  required StandardAlbumResolver standardAlbums,
}) {
  final filters = <CollectionFilter>{};
  if (rawList is! List) return filters;
  for (final raw in rawList) {
    if (raw is! Map) continue;
    final type = raw['type'];
    if (type == PathFilter.type && raw['standard'] is String) {
      final path = standardPath(raw['standard'] as String);
      if (path == null || path.isEmpty) return null;
      filters.add(PathFilter(path, reversed: raw['reversed'] == true));
      continue;
    }
    if (type == StoredAlbumFilter.type && raw['standard'] is String) {
      final albums = standardAlbums(raw['standard'] as String);
      if (albums.isEmpty) return null;
      final reversed = raw['reversed'] == true;
      if (albums.length == 1) {
        filters.add(StoredAlbumFilter(albums.single, null, reversed: reversed));
      } else {
        // Several variants/volumes of the same standard album are one OR-ed
        // condition; two album filters in the rule's set would AND instead.
        filters.add(
          SetOrFilter(
            {for (final album in albums) StoredAlbumFilter(album, null)},
            reversed: reversed,
          ),
        );
      }
      continue;
    }
    final filter = CollectionFilter.fromJson(raw);
    if (filter != null) filters.add(filter);
  }
  return filters;
}

/// Loads the built-in preset bundle shipped in assets.
Future<List<VisibleRangePresetDefinition>> loadVisibleRangePresetDefinitions({
  StandardPathResolver? standardPath,
  StandardAlbumResolver? standardAlbums,
}) async {
  final source = await rootBundle.loadString('assets/visible_range_presets.json');
  return parseVisibleRangePresetBundle(source, standardPath: standardPath, standardAlbums: standardAlbums);
}

String? _defaultStandardPath(String standard) {
  try {
    return switch (standard) {
      'dcim' => androidFileUtils.dcimPath,
      'pictures' => androidFileUtils.picturesPath,
      'movies' => androidFileUtils.moviesPath,
      'download' => androidFileUtils.downloadPath,
      _ => null,
    };
  } catch (_) {
    // Storage volumes are not ready yet (early startup or a test without
    // services); the caller retries once they are.
    return null;
  }
}

/// Default resolver used by the bundled asset.
List<String> defaultStandardAlbumPaths(String standard) {
  try {
    final volumes = androidFileUtils.storageVolumes;
    final roots = volumes.isNotEmpty ? [for (final volume in volumes) volume.path] : [androidFileUtils.primaryStorage];
    final dcimDirs = {for (final root in roots) pContext.join(root, AndroidFileUtils.standardDirDcim)};
    final pictureDirs = {for (final root in roots) pContext.join(root, AndroidFileUtils.standardDirPictures)};
    final candidates = switch (standard) {
      'camera' => [for (final dir in dcimDirs) pContext.join(dir, 'Camera')],
      'camera_100andro' => [for (final dir in dcimDirs) pContext.join(dir, '100ANDRO')],
      'camera_any' => [
        for (final dir in dcimDirs) pContext.join(dir, 'Camera'),
        for (final dir in dcimDirs) pContext.join(dir, '100ANDRO'),
      ],
      'screenshots_dcim' => [for (final dir in dcimDirs) pContext.join(dir, 'Screenshots')],
      'screenshots_pictures' => [for (final dir in pictureDirs) pContext.join(dir, 'Screenshots')],
      'screenshots' => [
        for (final dir in dcimDirs) pContext.join(dir, 'Screenshots'),
        for (final dir in pictureDirs) pContext.join(dir, 'Screenshots'),
      ],
      'pictures' => pictureDirs.toList(),
      'dcim' => dcimDirs.toList(),
      _ => const <String>[],
    };
    return candidates.where(_directoryExists).toSet().toList()..sort();
  } catch (_) {
    // Storage volumes are not ready yet, or there is no primary volume.
    return const [];
  }
}

bool _directoryExists(String path) {
  try {
    return Directory(path).existsSync();
  } catch (_) {
    return false;
  }
}
