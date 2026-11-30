import 'package:aves/model/selection.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/widgets/common/grid/selector.dart';
import 'package:aves/widgets/common/grid/sections/list_layout.dart';
import 'package:aves/widgets/common/grid/sliver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../common.dart';

/// A layout that resolves each press to the row under it and records the
/// content-space position the gesture computed.
class _RowLayout extends SectionedListLayout<int> {
  static const _rowHeight = 40;

  final int rowCount;
  final int? forcedItem;

  Offset? lastPosition;

  new({
    required this.rowCount,
    this.forcedItem,
  }) : super(sections: const {}, showHeaders: true, spacing: 0, horizontalPadding: 0, sectionLayouts: const []);

  @override
  Rect? getTileRect(int item) => null;

  @override
  int? getItemAt(Offset position) {
    lastPosition = position;
    if (forcedItem != null) return forcedItem;
    final index = position.dy ~/ _rowHeight;
    return index >= 0 && index < rowCount ? index : null;
  }
}

/// A real scroll view with the collection page's shape: the app bar, then
/// whatever sliver the page adds, then the sections.
class _Harness {
  final int rowCount;
  final double appBarHeight;
  final int? forcedItem;
  final bool Function(int item, Set<int> selected)? sameSelectionScope;

  late final _RowLayout layout = _RowLayout(rowCount: rowCount, forcedItem: forcedItem);
  late final Selection<int> selection = Selection(toSelectableItems: null);
  late final ValueNotifier<double> appBarHeightNotifier = ValueNotifier(appBarHeight);
  final ScrollController scrollController = ScrollController();
  final GlobalKey scrollableKey = GlobalKey();

  new({
    required this.rowCount,
    this.appBarHeight = 0,
    this.forcedItem,
    this.sameSelectionScope,
  });

  Future<void> pump(WidgetTester tester, {double headerHeight = 0}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<Selection<int>>.value(value: selection),
            Provider<SectionedListLayout<int>>.value(value: layout),
            Provider<MediaQueryData>.value(value: const MediaQueryData()),
          ],
          child: Scaffold(
            body: GridSelectionGestureDetector<int>(
              scrollableKey: scrollableKey,
              items: [for (var i = 0; i < rowCount; i++) i],
              scrollController: scrollController,
              appBarHeightNotifier: appBarHeightNotifier,
              sameSelectionScope: sameSelectionScope,
              child: CustomScrollView(
                key: scrollableKey,
                controller: scrollController,
                slivers: [
                  if (appBarHeight > 0) SliverToBoxAdapter(child: SizedBox(height: appBarHeight)),
                  if (headerHeight > 0) SliverToBoxAdapter(child: SizedBox(height: headerHeight)),
                  const SectionedListSliver<int>(),
                  const SliverToBoxAdapter(child: SizedBox(height: 1000)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  void dispose() {
    scrollController.dispose();
    selection.dispose();
    appBarHeightNotifier.dispose();
  }
}

void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  setUp(() async {
    await setUpServices();
  });

  Future<_Harness> pumpHarness(
    WidgetTester tester, {
    required int rowCount,
    double appBarHeight = 0,
    double headerHeight = 0,
    int? forcedItem,
    bool Function(int item, Set<int> selected)? sameSelectionScope,
  }) async {
    final harness = _Harness(
      rowCount: rowCount,
      appBarHeight: appBarHeight,
      forcedItem: forcedItem,
      sameSelectionScope: sameSelectionScope,
    );
    addTearDown(harness.dispose);
    await harness.pump(tester, headerHeight: headerHeight);
    return harness;
  }

  Future<void> longPressAt(WidgetTester tester, Offset position) async {
    final gesture = await tester.startGesture(position);
    await tester.pump(settings.longPressTimeout + const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump();
  }

  testWidgets('a press resolves against the sections, below the app bar and any header', (tester) async {
    final harness = await pumpHarness(tester, rowCount: 6, appBarHeight: 40, headerHeight: 80);

    await longPressAt(tester, const Offset(20, 160));

    // 160 - 40 (app bar) - 80 (header) = 40, i.e. the second row.
    expect(harness.layout.lastPosition?.dy, 40);
    expect(harness.selection.isSelected([1]), isTrue);
    expect(harness.selection.isSelecting, isTrue);
  });

  testWidgets('a sliver inserted after the first layout moves the press origin', (tester) async {
    final harness = await pumpHarness(tester, rowCount: 6, appBarHeight: 40);

    await longPressAt(tester, const Offset(20, 160));
    expect(harness.layout.lastPosition?.dy, 120);

    harness.selection.browse();
    // The batch waiting card loads after the first frame. Its extent must be
    // part of the origin from the next press on, without the page measuring it.
    await harness.pump(tester, headerHeight: 80);

    await longPressAt(tester, const Offset(20, 160));
    expect(harness.layout.lastPosition?.dy, 40);
    expect(harness.selection.isSelected([1]), isTrue);
  });

  testWidgets('a scrolled view subtracts the scroll offset', (tester) async {
    final harness = await pumpHarness(tester, rowCount: 20, appBarHeight: 40, headerHeight: 80);

    harness.scrollController.jumpTo(100);
    // A press right after a scroll is ignored by design; let the guard expire.
    await tester.pump(settings.longPressTimeout + const Duration(milliseconds: 200));

    await longPressAt(tester, const Offset(20, 60));

    // 100 (scroll) + 60 - 40 (app bar) - 80 (header) = 40.
    expect(harness.layout.lastPosition?.dy, 40);
  });

  testWidgets('a row outside the selectable list does not start a selection', (tester) async {
    final harness = await pumpHarness(tester, rowCount: 3, forcedItem: 99);

    await longPressAt(tester, const Offset(20, 20));

    expect(harness.layout.lastPosition, isNotNull);
    expect(harness.selection.isSelecting, isFalse);
    expect(harness.selection.selectedItemCount, 0);
  });

  testWidgets('the selection scope keeps a press from the other grid', (tester) async {
    final harness = await pumpHarness(
      tester,
      rowCount: 5,
      sameSelectionScope: (item, selected) => item.isEven,
    );

    // Start the selection on row 0, extend it to row 2 (both even).
    await longPressAt(tester, const Offset(20, 20));
    await longPressAt(tester, const Offset(20, 100));
    expect(harness.selection.isSelected([0, 2]), isTrue);

    // Row 3 is outside the scope: the press is ignored instead of adding it.
    await longPressAt(tester, const Offset(20, 140));
    expect(harness.layout.lastPosition?.dy, 140);
    expect(harness.selection.isSelected([3]), isFalse);
    expect(harness.selection.selectedItemCount, 2);
  });
}
