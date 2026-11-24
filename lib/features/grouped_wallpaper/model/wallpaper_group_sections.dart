import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_candidate.dart';

/// Candidate id prefix of an empty section placeholder.
const String wallpaperGroupSectionNoneIdPrefix = 'wallpaper.group.sectionNone.';

VisibleRangeCandidate _sectionNone(VisibleRangeCandidateKind kind) => VisibleRangeCandidate(
  id: '$wallpaperGroupSectionNoneIdPrefix${kind.name}',
  kind: kind,
  filters: const {},
  labelKey: 'wallpaperGroupSectionNone',
  placeholder: true,
);

/// The base placeholder: an internal empty filter that matches nothing.
///
/// A group without an explicit source has no wallpaper material. The tile says
/// so with a zero count instead of standing for 「all images」.
VisibleRangeCandidate _emptyBase() => VisibleRangeCandidate(
  id: '${wallpaperGroupSectionNoneIdPrefix}base',
  kind: VisibleRangeCandidateKind.base,
  filters: {wallpaperDenyAllFilter()},
  labelKey: 'wallpaperGroupBaseEmpty',
  placeholder: true,
);

/// Whether [candidate] is one of the group's own base sources.
bool isWallpaperGroupBaseCandidate(VisibleRangeCandidate candidate) => candidate.kind == VisibleRangeCandidateKind.base && !candidate.placeholder;

/// What tapping a base tile asks the pool to do.
///
/// The base is a union, so a source tile toggles only its own mark on the lamped
/// surface. There is no 「all images」 shortcut: a user who wants every image
/// pins that filter into the base explicitly.
enum WallpaperBaseTap { none, toggleRule }

WallpaperBaseTap wallpaperBaseTap(VisibleRangeCandidate candidate) {
  if (candidate.placeholder || candidate.readOnly) return WallpaperBaseTap.none;
  if (candidate.rule != null) return WallpaperBaseTap.toggleRule;
  return WallpaperBaseTap.none;
}

/// The group page's three condition sections, built from the group's pool.
///
/// Every condition appears exactly once, whatever surface marks it: home and
/// lock share the pool, so the sections are the pool's list, not a per-surface
/// copy. [active] decides which mark the tiles read as "on"; the other mark stays
/// visible on the tile.
///
/// The gallery's group list never enters this builder: a wallpaper group owns
/// its sources and rules, and conditions are added by pinning from a media set.
/// An empty base or rule section keeps one placeholder slot so the page shows
/// that the section exists instead of hiding it.
List<VisibleRangeCandidateSection> buildWallpaperGroupPoolSections({required VisibleRange pool, required WallpaperSurface active}) {
  final mask = WallpaperConditionSurfaces.of(active);

  VisibleRangeCandidate fromRule(VisibleRangeRule rule) => VisibleRangeCandidate.fromRule(rule).copyWithSurfaceMarks(
    surfaces: rule.surfaces,
    active: rule.surfaces & mask != 0,
  );

  final sources = pool.rulesOf(VisibleRangeRuleKind.source);
  final base = sources.isEmpty ? <VisibleRangeCandidate>[_emptyBase()] : [for (final rule in sources) fromRule(rule)];

  List<VisibleRangeCandidate> rulesOf(VisibleRangeRuleKind kind) {
    final rules = pool.rulesOf(kind);
    if (rules.isEmpty) {
      return [
        _sectionNone(
          kind == VisibleRangeRuleKind.restriction ? VisibleRangeCandidateKind.restriction : VisibleRangeCandidateKind.supplement,
        ),
      ];
    }
    return [for (final rule in rules) fromRule(rule)];
  }

  final baseSection = VisibleRangeCandidateSection(kind: VisibleRangeCandidateKind.base, candidates: base);
  final restrictionSection = VisibleRangeCandidateSection(kind: VisibleRangeCandidateKind.restriction, candidates: rulesOf(VisibleRangeRuleKind.restriction));
  final supplementSection = VisibleRangeCandidateSection(kind: VisibleRangeCandidateKind.supplement, candidates: rulesOf(VisibleRangeRuleKind.supplement));
  return [
    baseSection,
    if (pool.order.isIntersectFirst) ...[restrictionSection, supplementSection] else ...[supplementSection, restrictionSection],
  ];
}

/// The conditions one surface actually applies, for the surface summary section.
///
/// The list is read-only: it says what that surface shows, and the pool sections
/// above are where the same conditions are edited. A surface that applies nothing
/// keeps one 「None」 slot so the section never collapses to an empty header.
///
/// [includeResult] prepends the result preview, so the lamped surface shows what
/// its conditions produce before listing them: the page uses it instead of a
/// separate "current range" section, which would repeat the same conditions.
List<VisibleRangeCandidate> buildWallpaperGroupSurfaceCandidates({required VisibleRange range, bool includeResult = false}) {
  final conditions = [
    for (final kind in [VisibleRangeRuleKind.source, ...range.order.isIntersectFirst ? [VisibleRangeRuleKind.restriction, VisibleRangeRuleKind.supplement] : [VisibleRangeRuleKind.supplement, VisibleRangeRuleKind.restriction]])
      for (final rule in range.activeRulesOf(kind)) VisibleRangeCandidate.fromRule(rule),
  ];
  return [
    if (includeResult) VisibleRangeCandidate.gallery,
    if (conditions.isEmpty)
      const VisibleRangeCandidate(
        id: '${wallpaperGroupSectionNoneIdPrefix}surface',
        kind: VisibleRangeCandidateKind.base,
        filters: {},
        labelKey: 'wallpaperGroupSectionNone',
        placeholder: true,
      )
    else
      ...conditions,
  ];
}
