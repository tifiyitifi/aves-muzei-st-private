import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group_sections.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_candidate.dart';
import 'package:aves/features/visible_range/view/visible_range_section_key.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The wallpaper group page is built from the group's own condition pool.
void main() {
  setUpAll(() {
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  const sourceId = 'src';

  VisibleRange pool({
    Set<CollectionFilter> source = const {},
    int sourceSurfaces = WallpaperConditionSurfaces.all,
    List<VisibleRangeRule> rules = const [],
  }) => VisibleRange(
    id: 'wallpaper.group.dcim.range',
    scope: VisibleRangeScope.wallpaper,
    ownerId: 'wallpaper.group.dcim',
    rules: [
      if (source.isNotEmpty)
        VisibleRangeRule(
          id: sourceId,
          rangeId: 'wallpaper.group.dcim.range',
          kind: VisibleRangeRuleKind.source,
          label: '@wallpaperGroupDefaultDcim',
          filters: source,
          surfaces: sourceSurfaces,
        ),
      ...rules,
    ],
  );

  VisibleRangeRule rule(
    String id,
    VisibleRangeRuleKind kind, {
    int surfaces = WallpaperConditionSurfaces.all,
    Set<CollectionFilter> filters = const {},
  }) => VisibleRangeRule(
    id: id,
    rangeId: 'wallpaper.group.dcim.range',
    kind: kind,
    filters: filters.isEmpty ? {MimeFilter.image} : filters,
    surfaces: surfaces,
  );

  test('the source section lists only real sources and never shows a gallery preset', () {
    final sections = buildWallpaperGroupPoolSections(
      pool: pool(source: {PathFilter('/dcim')}),
      active: WallpaperSurface.home,
    );
    final base = sections.first;
    expect(base.kind, VisibleRangeCandidateKind.base);
    expect(base.candidates.map((candidate) => candidate.id), [sourceId]);
    final source = base.candidates.single;
    expect(source.placeholder, isFalse);
    expect(source.labelKey, 'wallpaperGroupDefaultDcim');
    expect(source.active, isTrue);
    expect(source.filters, {PathFilter('/dcim')});
    expect(source.surfaces, WallpaperConditionSurfaces.all);
    // No gallery preset catalogue ever enters a group.
    expect(sections.expand((section) => section.candidates).where((candidate) => candidate.preset != null), isEmpty);
    expect(sections.expand((section) => section.candidates).where((candidate) => candidate.isBuiltinRule), isEmpty);
  });

  test('an empty group keeps one internal empty base placeholder', () {
    final base = buildWallpaperGroupPoolSections(pool: pool(), active: WallpaperSurface.home).first;
    final placeholder = base.candidates.single;
    expect(placeholder.id, '${wallpaperGroupSectionNoneIdPrefix}base');
    expect(placeholder.placeholder, isTrue);
    expect(placeholder.labelKey, 'wallpaperGroupBaseEmpty');
    expect(placeholder.filters, {wallpaperDenyAllFilter()});
    expect(placeholder.isApplicable, isFalse);
  });

  test('a pinned whole-image filter appears as a base source', () {
    final base = buildWallpaperGroupPoolSections(
      pool: pool(source: {MimeFilter.image}),
      active: WallpaperSurface.home,
    ).first;
    expect(base.candidates.map((candidate) => candidate.id), [sourceId]);
    expect(base.candidates.single.filters, {MimeFilter.image});
    expect(base.candidates.single.placeholder, isFalse);
    expect(base.candidates.single.isApplicable, isTrue);
  });

  test('the base header counts the sources marked on the lamped surface', () {
    final markedForLock = pool(source: {PathFilter('/dcim')}, sourceSurfaces: WallpaperConditionSurfaces.lock);
    String countFor(WallpaperSurface surface) {
      final base = buildWallpaperGroupPoolSections(pool: markedForLock, active: surface).first;
      return visibleRangeSectionCountText(base.kind, base.candidates);
    }

    // The source is the base's only real member.
    expect(countFor(WallpaperSurface.home), '0/1');
    expect(countFor(WallpaperSurface.lock), '1/1');
  });

  test('an empty base has no count while its placeholder stays', () {
    final base = buildWallpaperGroupPoolSections(pool: pool(), active: WallpaperSurface.home).first;
    expect(base.candidates.single.placeholder, isTrue);
    expect(visibleRangeSectionCountText(base.kind, base.candidates), isEmpty);
  });

  test('an empty rule section keeps one None slot; a populated one drops it', () {
    final empty = buildWallpaperGroupPoolSections(pool: pool(), active: WallpaperSurface.home);
    final restrictions = empty.firstWhere((section) => section.kind == VisibleRangeCandidateKind.restriction);
    expect(restrictions.candidates, hasLength(1));
    expect(restrictions.candidates.single.placeholder, isTrue);
    expect(restrictions.candidates.single.labelKey, 'wallpaperGroupSectionNone');

    final populated = buildWallpaperGroupPoolSections(
      pool: pool(rules: [rule('r1', VisibleRangeRuleKind.restriction)]),
      active: WallpaperSurface.home,
    );
    final populatedRestrictions = populated.firstWhere((section) => section.kind == VisibleRangeCandidateKind.restriction);
    expect(populatedRestrictions.candidates.map((candidate) => candidate.id), ['r1']);
  });

  test('a condition stored once is listed once and carries both surface marks', () {
    final sections = buildWallpaperGroupPoolSections(
      pool: pool(rules: [rule('r1', VisibleRangeRuleKind.restriction)]),
      active: WallpaperSurface.home,
    );
    final candidates = sections.expand((section) => section.candidates).where((candidate) => candidate.rule != null).toList();
    expect(candidates, hasLength(1));
    expect(candidates.single.id, 'r1');
    expect(candidates.single.surfaces, WallpaperConditionSurfaces.all);
    expect(candidates.single.active, isTrue);

    // The same condition, read from the other surface: still one row, active too.
    final lock = buildWallpaperGroupPoolSections(
      pool: pool(rules: [rule('r1', VisibleRangeRuleKind.restriction)]),
      active: WallpaperSurface.lock,
    ).expand((section) => section.candidates).where((candidate) => candidate.rule != null).single;
    expect(lock.id, 'r1');
    expect(lock.active, isTrue);
  });

  test('the edited surface reads the mark as its switch', () {
    final sections = buildWallpaperGroupPoolSections(
      pool: pool(rules: [rule('r1', VisibleRangeRuleKind.restriction, surfaces: WallpaperConditionSurfaces.lock)]),
      active: WallpaperSurface.home,
    );
    final candidate = sections.expand((section) => section.candidates).firstWhere((candidate) => candidate.rule != null);
    // Home does not use it, so its own state is off, while the lock mark is kept.
    expect(candidate.active, isFalse);
    expect(candidate.surfaces, WallpaperConditionSurfaces.lock);
  });

  test('a surface summary lists what that surface applies', () {
    final range = VisibleRange(
      id: 'wallpaper.group.dcim.lock.range',
      scope: VisibleRangeScope.wallpaper,
      ownerId: 'wallpaper.group.dcim.lock',
      rules: [
        VisibleRangeRule(
          id: sourceId,
          rangeId: 'wallpaper.group.dcim.lock.range',
          kind: VisibleRangeRuleKind.source,
          label: 'DCIM',
          filters: {PathFilter('/dcim')},
        ),
        rule('r1', VisibleRangeRuleKind.restriction),
        rule('r2', VisibleRangeRuleKind.supplement, surfaces: 0).copyWith(active: false),
      ],
    );
    final candidates = buildWallpaperGroupSurfaceCandidates(range: range);
    expect(candidates.map((candidate) => candidate.id), [sourceId, 'r1']);
    expect(candidates.where((candidate) => candidate.placeholder), isEmpty);
  });

  test('a surface summary can lead with the result preview', () {
    final range = VisibleRange(
      id: 'wallpaper.group.dcim.range',
      scope: VisibleRangeScope.wallpaper,
      ownerId: 'wallpaper.group.dcim',
      rules: [
        VisibleRangeRule(
          id: sourceId,
          rangeId: 'wallpaper.group.dcim.range',
          kind: VisibleRangeRuleKind.source,
          label: 'DCIM',
          filters: {PathFilter('/dcim')},
        ),
        rule('r1', VisibleRangeRuleKind.restriction),
      ],
    );
    final candidates = buildWallpaperGroupSurfaceCandidates(range: range, includeResult: true);
    // The lamped surface reads like the gallery page's current-range section:
    // the result first, then the conditions that produce it.
    expect(candidates.map((candidate) => candidate.id), [VisibleRangeCandidate.galleryId, sourceId, 'r1']);
    expect(candidates.first.isGallery, isTrue);
    // The preview is not a condition: it cannot be selected or applied.
    expect(candidates.first.isApplicable, isFalse);
  });

  test('an empty surface summary keeps one None slot', () {
    const range = VisibleRange(
      id: 'wallpaper.group.dcim.lock.range',
      scope: VisibleRangeScope.wallpaper,
      ownerId: 'wallpaper.group.dcim.lock',
    );
    final candidates = buildWallpaperGroupSurfaceCandidates(range: range);
    expect(candidates, hasLength(1));
    expect(candidates.single.placeholder, isTrue);

    // The result preview does not replace the None slot: an empty surface still
    // says it applies nothing, even when it is the lamped one.
    final withResult = buildWallpaperGroupSurfaceCandidates(range: range, includeResult: true);
    expect(withResult.map((candidate) => candidate.id), [VisibleRangeCandidate.galleryId, '${wallpaperGroupSectionNoneIdPrefix}surface']);
  });
}
