import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// Localized detail lines for one action in the share/wallpaper info panel.
///
/// The panel is a summary of what the preset will do, so it shows the values
/// the editor would show, one labelled line each. An empty list means the tool
/// has no configurable value (for example refreshing the original's time).
List<String> batchActionDetails(AppLocalizations l10n, BatchAction action) {
  String detail(String label, String value) => l10n.batchActionDetail(label, value);
  String percent(String label, num value) => detail(label, '${value.round()}%');
  String onOff(bool value) => value ? l10n.batchActionOn : l10n.batchActionOff;
  final settings = action.settings;
  switch (action.kind) {
    case BatchToolKind.footer:
      final edge = BandEdge.parse(settings['edge'] as String?, atTop: settings['atTop'] == true);
      final band = ((settings['bandPercent'] ?? settings['bandHeightPercent']) as num?)?.toInt() ?? 8;
      final textSize = (settings['textSizePercent'] as num?)?.toInt() ?? 55;
      final text = settings['text'] as String? ?? '';
      return [
        detail(l10n.batchEditorFooterEdge, _edgeLabel(l10n, edge)),
        percent(l10n.batchEditorFooterBandHeight, band),
        percent(l10n.batchEditorFooterTextSize, textSize),
        if (text.isNotEmpty) detail(l10n.batchEditorFooterText, text),
        if (text.isEmpty) detail(l10n.batchEditorFooterIncludeExtension, onOff(settings['includeExtension'] == true)),
      ];
    case BatchToolKind.footerTrim:
      final edges = BandEdge.parseEdges(settings['edges'] ?? settings['edge']);
      return [
        detail(l10n.batchEditorFooterTrimEdges, edges.map((edge) => _edgeLabel(l10n, edge)).join(' / ')),
        detail(l10n.batchEditorFooterTrimAuto, onOff(settings['autoDetect'] != false)),
      ];
    case BatchToolKind.resize:
      final longEdge = (settings['maxLongEdge'] as num?)?.toInt() ?? 0;
      final percentValue = (settings['percent'] as num?)?.toInt() ?? 100;
      return [
        if (longEdge > 0) detail(l10n.batchEditorResizeLongEdge, '$longEdge px'),
        percent(l10n.batchEditorResizePercent, percentValue),
      ];
    case BatchToolKind.convert:
      final format = settings['format'] as String? ?? 'keep';
      final quality = (settings['quality'] as num?)?.toInt() ?? 100;
      return [
        _formatLabel(l10n, format),
        if (format != 'keep') detail(l10n.batchEditorConvertQuality, '$quality'),
      ];
    case BatchToolKind.filter:
      return [
        settings['name'] as String? ?? '',
        percent(l10n.batchEditorFilterIntensity, ((settings['intensity'] as num?)?.toDouble() ?? 1) * 100),
      ];
    case BatchToolKind.adjust:
      return [
        settings['name'] as String? ?? '',
        detail(l10n.batchEditorAdjustValue, (settings['value'] as num?)?.toDouble().toStringAsFixed(2) ?? '0.00'),
      ];
    case BatchToolKind.rotate:
      return [detail(l10n.batchEditorRotateAngle, l10n.batchEditorDegrees(((settings['angle'] as num?)?.toInt() ?? 90)))];
    case BatchToolKind.flip:
      return [settings['horizontal'] == false ? l10n.batchEditorFlipVertical : l10n.batchEditorFlipHorizontal];
    case BatchToolKind.crop:
      final rect = (settings['rect'] as List?)?.map((value) => (value as num).toDouble()).toList();
      if (rect == null || rect.length != 4) return const [];
      return [
        percent(l10n.batchEditorCropLeft, rect[0] * 100),
        percent(l10n.batchEditorCropTop, rect[1] * 100),
        percent(l10n.batchEditorCropRight, (1 - rect[2]) * 100),
        percent(l10n.batchEditorCropBottom, (1 - rect[3]) * 100),
      ];
    case BatchToolKind.tagAdd:
    case BatchToolKind.tagRemove:
      return [detail(l10n.batchEditorTagLabel, settings['tag'] as String? ?? '')];
    case BatchToolKind.rating:
      final rating = (settings['rating'] as num?)?.toInt();
      return [detail(l10n.batchEditorRatingLabel, rating == null || rating == 0 ? l10n.triageRatingNone : l10n.triageRatingValue(rating))];
    case BatchToolKind.favourite:
      return [settings['value'] == false ? l10n.triageSettingsFavouriteRemove : l10n.triageSettingsFavouriteAdd];
    case BatchToolKind.copyName:
      return [
        detail(l10n.batchEditorCopyNameIncludeExtension, onOff(settings['includeExtension'] == true)),
        detail(l10n.batchEditorCopyNameBlankLine, onOff(settings['blankLineBetween'] != false)),
      ];
    case BatchToolKind.fileMove:
    case BatchToolKind.fileCopy:
      return [detail(l10n.batchPresetTarget, settings['relativePath'] as String? ?? '')];
    case BatchToolKind.recipe:
      final ops = settings['ops'];
      return [detail(l10n.batchEditorRecipeReadOnly, ops is List ? '${ops.length}' : '0')];
    case BatchToolKind.output:
      return [detail(l10n.batchSinkLabel, _outputTarget(l10n, action))];
    case BatchToolKind.refreshTime:
    case BatchToolKind.refreshSourceTime:
    case BatchToolKind.fileTrash:
      return const [];
  }
}

/// One-line title of the chain for the info panel.
String batchChainSummary(BuildContext context, List<BatchAction> actions) {
  final l10n = context.l10n;
  if (actions.isEmpty) return l10n.batchShareConfirmNoActions;
  return actions.map((action) => batchToolInfo(action.kind).title(context)).join(' · ');
}

String _outputTarget(AppLocalizations l10n, BatchAction action) => switch (action.outputMode) {
  BatchOutputMode.sink => action.outputSinkId,
  BatchOutputMode.albumCopy => '${l10n.batchOutputModeAlbumCopy}: ${action.outputRelativePath}',
  BatchOutputMode.albumMove => '${l10n.batchOutputModeAlbumMove}: ${action.outputRelativePath}',
  BatchOutputMode.none => l10n.batchSinkNoOutput,
};

String _edgeLabel(AppLocalizations l10n, BandEdge edge) => switch (edge) {
  BandEdge.top => l10n.batchEditorFooterEdgeTop,
  BandEdge.bottom => l10n.batchEditorFooterEdgeBottom,
  BandEdge.left => l10n.batchEditorFooterEdgeLeft,
  BandEdge.right => l10n.batchEditorFooterEdgeRight,
};

String _formatLabel(AppLocalizations l10n, String format) => switch (format) {
  'jpeg' => l10n.batchEditorFormatJpeg,
  'png' => l10n.batchEditorFormatPng,
  'webp' => l10n.batchEditorFormatWebp,
  _ => l10n.batchEditorFormatKeep,
};
