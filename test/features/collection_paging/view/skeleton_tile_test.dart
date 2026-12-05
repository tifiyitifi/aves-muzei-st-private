import 'package:aves/features/collection_paging/model/collection_placeholder_mode.dart';
import 'package:aves/features/collection_paging/view/skeleton_shade.dart';
import 'package:aves/features/collection_paging/view/skeleton_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('skeleton shade seed', () {
    test('neutral ignores the section and the slot', () {
      final first = skeletonShadeSeed(mode: .neutral, sectionSeed: 7, slotSeed: 11);
      final second = skeletonShadeSeed(mode: .neutral, sectionSeed: 99, slotSeed: 3);
      expect(first, second);
    });

    test('section keeps one seed per section and separates sections', () {
      final first = skeletonShadeSeed(mode: .section, sectionSeed: 7, slotSeed: 11);
      final sameSection = skeletonShadeSeed(mode: .section, sectionSeed: 7, slotSeed: 3);
      final otherSection = skeletonShadeSeed(mode: .section, sectionSeed: 8, slotSeed: 11);
      expect(sameSection, first);
      expect(otherSection, isNot(first));
    });

    test('slot separates the tiles of one section', () {
      final seeds = {for (var i = 0; i < 16; i++) skeletonShadeSeed(mode: .slot, sectionSeed: 7, slotSeed: i)};
      expect(seeds.length, greaterThan(1));
    });
  });

  group('SkeletonTile', () {
    Future<void> expectStableShade(WidgetTester tester, CollectionPlaceholderMode mode) async {
      const tileKey = ValueKey('skeleton');
      late StateSetter rebuildParent;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuildParent = setState;
              return Center(
                child: SkeletonTile(
                  key: tileKey,
                  tileSize: const Size(100, 100),
                  mode: mode,
                  sectionSeed: 7,
                ),
              );
            },
          ),
        ),
      );

      Color shade() => tester.widget<Container>(find.descendant(of: find.byKey(tileKey), matching: find.byType(Container)).first).color!;

      final first = shade();
      rebuildParent(() {});
      await tester.pump();
      expect(shade(), first);
    }

    testWidgets('keeps its neutral shade across a rebuild', (tester) => expectStableShade(tester, .neutral));

    testWidgets('keeps its section shade across a rebuild', (tester) => expectStableShade(tester, .section));

    testWidgets('keeps its slot shade across a rebuild', (tester) => expectStableShade(tester, .slot));
  });
}
