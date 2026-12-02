import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_presets.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

/// A preset is a starting point, not a hidden preference: its chain is what the
/// run sheet shows, and the built-in one must not silently do more than its name.
void main() {
  List<BatchToolKind> kindsOf(BatchPreset preset) => batchPresetActions(preset).map((action) => action.kind).toList();

  group('BatchPreset', () {
    test('the footer preset leaves the dates alone', () {
      final actions = batchPresetActions(BatchPreset.footerBottom);

      expect(actions.map((action) => action.kind), [BatchToolKind.footer]);
      expect(actions.single.settings['edge'], 'bottom');
      expect(actions.single.settings['includeExtension'], isFalse);
    });

    test('the fresh-dates preset changes no pixels', () {
      final actions = batchPresetActions(BatchPreset.copyWithFreshDates);

      expect(actions.map((action) => action.kind), [BatchToolKind.refreshTime]);
    });

    test('the removal preset detects the band per image', () {
      final actions = batchPresetActions(BatchPreset.removeFooterBottom);

      expect(actions.map((action) => action.kind), [BatchToolKind.footerTrim]);
      expect(actions.single.settings['autoDetect'], isTrue);
      expect(actions.single.settings['edges'], ['bottom']);
    });

    test('the fresh-dates-and-names preset copies the names too', () {
      final actions = batchPresetActions(BatchPreset.copyNameWithFreshDates);

      expect(actions.map((action) => action.kind), [BatchToolKind.refreshTime, BatchToolKind.copyName]);
      expect(actions.last.settings['includeExtension'], isFalse);
    });

    test('the footer-and-names preset keeps the footer first', () {
      final actions = batchPresetActions(BatchPreset.footerAndCopyName);

      expect(actions.map((action) => action.kind), [BatchToolKind.footer, BatchToolKind.copyName]);
      expect(actions.last.settings['includeExtension'], isFalse);
    });

    test('every preset follows the run sheet tool order', () {
      final catalogOrder = {for (final (index, info) in batchRunnableCatalog.indexed) info.kind: index};

      for (final preset in BatchPreset.values) {
        final indices = kindsOf(preset).map((kind) => catalogOrder[kind]).toList();
        expect(indices, isNot(contains(isNull)), reason: '$preset names a tool the sheet cannot show');

        final ordered = indices.whereType<int>().toList();
        final sorted = [...ordered]..sort();
        expect(ordered, sorted, reason: '$preset is not in catalog order');
      }
    });
  });
}
