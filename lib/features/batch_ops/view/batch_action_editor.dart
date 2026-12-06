import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/album_pick_page.dart';
import 'package:aves/widgets/filter_grids/common/enums.dart';
import 'package:aves_model/aves_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Filter names exposed by the built-in editor (`ImageFilterTypes`).
const List<String> batchFilterNames = [
  'Lite',
  'Playa',
  'Honey',
  'Isla',
  'Desert',
  'Clay',
  'Palma',
  'Blush',
  'Alpaca',
  'Modena',
  'West',
  'Metro',
  'Reel',
  'Bazaar',
  'Ollie',
  'Onyx',
  'Eiffel',
  'Vogue',
  'Vista',
  'Astro',
  'Negative',
];

/// One variable filter with the range the native editor declares.
class BatchAdjustmentSpec {
  final String name;
  final double min;
  final double max;
  final double defaultValue;

  const new(this.name, this.min, this.max, this.defaultValue);
}

const List<BatchAdjustmentSpec> batchAdjustmentSpecs = [
  BatchAdjustmentSpec('Brightness', -1, 1, 0),
  BatchAdjustmentSpec('Contrast', 0, 2, 1),
  BatchAdjustmentSpec('Saturation', 0, 2, 1),
  BatchAdjustmentSpec('Warmth', -1, 1, 0),
  BatchAdjustmentSpec('Tint', -1, 1, 0),
  BatchAdjustmentSpec('Hue', -1, 1, 0),
  BatchAdjustmentSpec('Shadows', -1, 1, 0),
  BatchAdjustmentSpec('Highlights', -1, 1, 0),
  BatchAdjustmentSpec('Vignette', 0, 1, 0),
  BatchAdjustmentSpec('Sharpen', 3, 9, 5),
];

Future<BatchAction?> showBatchActionEditor(BuildContext context, BatchAction action) {
  return showDialog<BatchAction>(
    context: context,
    builder: (context) => _BatchActionEditorDialog(action: action),
  );
}

/// Picks a stored album and returns its primary-volume relative path.
///
/// The native batch writer addresses output with a MediaStore relative path,
/// so the absolute album path the picker returns is normalised once here
/// instead of at run time. Returns null when the picker is dismissed or the
/// album is not addressable.
Future<String?> pickBatchAlbumPath(BuildContext context, {required bool copy}) async {
  final filter = await pickAlbum(
    context: context,
    moveType: copy ? MoveType.copy : MoveType.move,
    chipTypes: {AlbumChipType.stored},
    initialGroup: null,
  );
  if (filter is! StoredAlbumFilter || !context.mounted) return null;
  final relative = androidFileUtils.relativeDirectoryFromPath(filter.album);
  if (relative == null || relative.relativeDir.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.batchEditorDestinationUnsupported)));
    return null;
  }
  return relative.relativeDir;
}

class _BatchActionEditorDialog extends StatefulWidget {
  final BatchAction action;

  const new({required this.action});

  @override
  State<_BatchActionEditorDialog> createState() => _BatchActionEditorDialogState();
}

class _BatchActionEditorDialogState extends State<_BatchActionEditorDialog> {
  late BatchAction _action = widget.action;
  late final TextEditingController _footerText = TextEditingController(text: _action.settings['text'] as String? ?? '');
  late final TextEditingController _resizeLongEdge = TextEditingController(text: '${(_action.settings['maxLongEdge'] as num?)?.toInt() ?? 0}');
  late final TextEditingController _tag = TextEditingController(text: _action.settings['tag'] as String? ?? '');

  @override
  void dispose() {
    _footerText.dispose();
    _resizeLongEdge.dispose();
    _tag.dispose();
    super.dispose();
  }

  void _update(Map<String, Object?> settings) {
    setState(() => _action = _action.copyWith(settings: settings));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = batchToolInfo(_action.kind);
    return AlertDialog(
      title: Text(info.title(context)),
      content: SingleChildScrollView(child: _buildBody(context)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _action),
          child: Text(l10n.applyButtonLabel),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    switch (_action.kind) {
      case BatchToolKind.filter:
        return _buildFilter(l10n);
      case BatchToolKind.adjust:
        return _buildAdjust(l10n);
      case BatchToolKind.rotate:
        return _buildRotate(l10n);
      case BatchToolKind.flip:
        return _buildFlip(l10n);
      case BatchToolKind.crop:
        return _buildCrop(l10n);
      case BatchToolKind.resize:
        return _buildResize(l10n);
      case BatchToolKind.convert:
        return _buildConvert(l10n);
      case BatchToolKind.footer:
        return _buildFooter(l10n);
      case BatchToolKind.footerTrim:
        return _buildFooterTrim(l10n);
      case BatchToolKind.copyName:
        return _buildCopyName(l10n);
      case BatchToolKind.refreshTime:
        return Text(l10n.batchEditorRefreshTimeLegacy);
      case BatchToolKind.refreshSourceTime:
        return Text(l10n.batchEditorRefreshSourceTimeDescription);
      case BatchToolKind.recipe:
        return Text(l10n.batchEditorRecipeReadOnly);
      case BatchToolKind.output:
        return Text(l10n.batchOutputEditorHint);
      case BatchToolKind.fileMove:
      case BatchToolKind.fileCopy:
        return _buildDestination(context, l10n);
      case BatchToolKind.fileTrash:
        return _buildTrash(l10n);
      case BatchToolKind.tagAdd:
      case BatchToolKind.tagRemove:
        return _buildTag(l10n);
      case BatchToolKind.rating:
        return _buildRating(l10n);
      case BatchToolKind.favourite:
        return _buildFavourite(l10n);
    }
  }

  /// Picks a stored album and stores its primary-volume relative path.
  ///
  /// The native batch writer addresses output with a MediaStore relative path,
  /// so the absolute album path the picker returns is normalised once here
  /// instead of at run time.
  Future<void> _pickDestination(BuildContext context) async {
    final relative = await pickBatchAlbumPath(context, copy: _action.kind == BatchToolKind.fileCopy);
    if (relative == null || !context.mounted) return;
    setState(() => _action = _action.copyWith(settings: {..._action.settings, 'relativePath': relative}));
  }

  Widget _buildDestination(BuildContext context, AppLocalizations l10n) {
    final current = _action.settings['relativePath'] as String? ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(current.isEmpty ? l10n.batchEditorDestinationUnset : current),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _pickDestination(context),
          icon: const Icon(Icons.folder_outlined),
          label: Text(l10n.batchEditorPickDestination),
        ),
      ],
    );
  }

  Widget _buildTrash(AppLocalizations l10n) {
    final enabled = settings.enableBin;
    return Text(enabled ? l10n.batchEditorTrashDescription : l10n.batchEditorTrashBinDisabled);
  }

  Widget _buildTag(AppLocalizations l10n) {
    return TextField(
      controller: _tag,
      decoration: InputDecoration(
        labelText: l10n.batchEditorTagLabel,
        hintText: l10n.batchEditorTagHint,
      ),
      onChanged: (value) {
        final settings = {..._action.settings};
        if (value.trim().isEmpty) {
          settings.remove('tag');
        } else {
          settings['tag'] = value.trim();
        }
        _update(settings);
      },
    );
  }

  Widget _buildRating(AppLocalizations l10n) {
    final rating = (_action.settings['rating'] as num?)?.toInt() ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.batchEditorRatingLabel),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var value = 0; value <= 5; value++)
              ChoiceChip(
                label: Text(value == 0 ? l10n.triageRatingNone : l10n.triageRatingValue(value)),
                selected: rating == value,
                onSelected: (_) {
                  final settings = {..._action.settings};
                  if (value == 0) {
                    settings.remove('rating');
                  } else {
                    settings['rating'] = value;
                  }
                  _update(settings);
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFavourite(AppLocalizations l10n) {
    final value = _action.settings['value'] != false;
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment(value: true, label: Text(l10n.triageSettingsFavouriteAdd)),
        ButtonSegment(value: false, label: Text(l10n.triageSettingsFavouriteRemove)),
      ],
      selected: {value},
      onSelectionChanged: (values) => _update({..._action.settings, 'value': values.first}),
    );
  }

  Widget _buildFilter(AppLocalizations l10n) {
    final name = _action.settings['name'] as String? ?? batchFilterNames.first;
    final intensity = (_action.settings['intensity'] as num?)?.toDouble() ?? 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          isExpanded: true,
          value: batchFilterNames.contains(name) ? name : batchFilterNames.first,
          items: [for (final value in batchFilterNames) DropdownMenuItem(value: value, child: Text(value))],
          onChanged: (value) {
            if (value == null) return;
            _update({..._action.settings, 'name': value});
          },
        ),
        const SizedBox(height: 12),
        Text(l10n.batchEditorPercent(l10n.batchEditorFilterIntensity, (intensity * 100).round())),
        Slider(
          value: intensity.clamp(0, 1),
          min: 0,
          max: 1,
          divisions: 20,
          label: '${(intensity * 100).round()}%',
          onChanged: (value) => _update({..._action.settings, 'intensity': value}),
        ),
      ],
    );
  }

  Widget _buildAdjust(AppLocalizations l10n) {
    final name = _action.settings['name'] as String? ?? batchAdjustmentSpecs.first.name;
    final spec = batchAdjustmentSpecs.firstWhere((s) => s.name == name, orElse: () => batchAdjustmentSpecs.first);
    final value = (_action.settings['value'] as num?)?.toDouble() ?? spec.defaultValue;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          isExpanded: true,
          value: spec.name,
          items: [for (final item in batchAdjustmentSpecs) DropdownMenuItem(value: item.name, child: Text(item.name))],
          onChanged: (value) {
            if (value == null) return;
            final next = batchAdjustmentSpecs.firstWhere((s) => s.name == value);
            _update({'name': value, 'value': next.defaultValue});
          },
        ),
        const SizedBox(height: 12),
        Text(l10n.batchEditorNumber(l10n.batchEditorAdjustValue, value.toStringAsFixed(2))),
        Slider(
          value: value.clamp(spec.min, spec.max),
          min: spec.min,
          max: spec.max,
          divisions: 20,
          label: value.toStringAsFixed(2),
          onChanged: (value) => _update({..._action.settings, 'value': value}),
        ),
      ],
    );
  }

  Widget _buildRotate(AppLocalizations l10n) {
    final angle = (_action.settings['angle'] as num?)?.toDouble() ?? 90;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.batchEditorRotateAngle),
        const SizedBox(height: 12),
        SegmentedButton<double>(
          segments: [
            ButtonSegment(value: 90, label: Text(l10n.batchEditorDegrees(90))),
            ButtonSegment(value: 180, label: Text(l10n.batchEditorDegrees(180))),
            ButtonSegment(value: 270, label: Text(l10n.batchEditorDegrees(270))),
          ],
          selected: {angle == 180 ? 180 : (angle == 270 ? 270 : 90)},
          onSelectionChanged: (values) => _update({..._action.settings, 'angle': values.first}),
        ),
      ],
    );
  }

  Widget _buildFlip(AppLocalizations l10n) {
    final horizontal = _action.settings['horizontal'] != false;
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment(value: true, label: Text(l10n.batchEditorFlipHorizontal)),
        ButtonSegment(value: false, label: Text(l10n.batchEditorFlipVertical)),
      ],
      selected: {horizontal},
      onSelectionChanged: (values) => _update({..._action.settings, 'horizontal': values.first}),
    );
  }

  Widget _buildCrop(AppLocalizations l10n) {
    final raw = (_action.settings['rect'] as List?)?.map((value) => (value as num).toDouble()).toList();
    final rect = raw != null && raw.length == 4 ? raw : <double>[0, 0, 1, 1];
    final left = rect[0].clamp(0.0, 0.45);
    final top = rect[1].clamp(0.0, 0.45);
    final right = (1 - rect[2]).clamp(0.0, 0.45);
    final bottom = (1 - rect[3]).clamp(0.0, 0.45);

    void update(List<double> next) => _update({..._action.settings, 'rect': next});

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _marginSlider(l10n.batchEditorCropLeft, left, (value) => update([value, rect[1], rect[2], rect[3]])),
        _marginSlider(l10n.batchEditorCropTop, top, (value) => update([rect[0], value, rect[2], rect[3]])),
        _marginSlider(l10n.batchEditorCropRight, right, (value) => update([rect[0], rect[1], 1 - value, rect[3]])),
        _marginSlider(l10n.batchEditorCropBottom, bottom, (value) => update([rect[0], rect[1], rect[2], 1 - value])),
      ],
    );
  }

  Widget _marginSlider(String label, double value, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.batchEditorPercent(label, (value * 100).round())),
        Slider(
          value: value,
          min: 0,
          max: 0.45,
          divisions: 18,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildResize(AppLocalizations l10n) {
    final percent = (_action.settings['percent'] as num?)?.toInt() ?? 100;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _resizeLongEdge,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: l10n.batchEditorResizeLongEdge),
          onChanged: (value) {
            final next = int.tryParse(value) ?? 0;
            _update({..._action.settings, 'maxLongEdge': next});
          },
        ),
        const SizedBox(height: 12),
        Text(l10n.batchEditorPercent(l10n.batchEditorResizePercent, percent)),
        Slider(
          value: percent.clamp(10, 100).toDouble(),
          min: 10,
          max: 100,
          divisions: 18,
          onChanged: (value) => _update({..._action.settings, 'percent': value.round()}),
        ),
      ],
    );
  }

  Widget _buildConvert(AppLocalizations l10n) {
    const formats = ['keep', 'jpeg', 'png', 'webp'];
    final format = _action.settings['format'] as String? ?? 'keep';
    final quality = (_action.settings['quality'] as num?)?.toInt() ?? 100;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          isExpanded: true,
          value: formats.contains(format) ? format : 'keep',
          items: [
            DropdownMenuItem(value: 'keep', child: Text(l10n.batchEditorFormatKeep)),
            DropdownMenuItem(value: 'jpeg', child: Text(l10n.batchEditorFormatJpeg)),
            DropdownMenuItem(value: 'png', child: Text(l10n.batchEditorFormatPng)),
            DropdownMenuItem(value: 'webp', child: Text(l10n.batchEditorFormatWebp)),
          ],
          onChanged: (value) {
            if (value == null) return;
            _update({..._action.settings, 'format': value});
          },
        ),
        const SizedBox(height: 12),
        Text(l10n.batchEditorNumber(l10n.batchEditorConvertQuality, '$quality')),
        Slider(
          value: quality.clamp(50, 100).toDouble(),
          min: 50,
          max: 100,
          divisions: 10,
          onChanged: (value) => _update({..._action.settings, 'quality': value.round()}),
        ),
      ],
    );
  }

  Widget _buildFooter(AppLocalizations l10n) {
    final settings = _action.settings;
    final edge = BandEdge.parse(settings['edge'] as String?, atTop: settings['atTop'] == true);
    final rotation = BandRotation.parse(settings['rotation'] as String?, edge);
    final band = ((settings['bandPercent'] ?? settings['bandHeightPercent']) as num?)?.toInt() ?? 8;
    final textSize = (settings['textSizePercent'] as num?)?.toInt() ?? 55;
    final text = settings['text'] as String? ?? '';
    final includeExtension = settings['includeExtension'] == true;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _footerText,
          decoration: InputDecoration(
            labelText: l10n.batchEditorFooterText,
            hintText: l10n.batchEditorFooterTextHint,
          ),
          onChanged: (value) {
            final next = {...settings};
            if (value.isEmpty) {
              next.remove('text');
            } else {
              next['text'] = value;
            }
            _update(next);
          },
        ),
        const SizedBox(height: 12),
        Text(l10n.batchEditorFooterEdge),
        DropdownButton<BandEdge>(
          isExpanded: true,
          value: edge,
          items: [for (final value in BandEdge.values) DropdownMenuItem(value: value, child: Text(_edgeLabel(l10n, value)))],
          onChanged: (value) {
            if (value == null) return;
            // Follow the new side's default only while the user has not flipped
            // the current one; an explicit choice survives an edge change.
            final currentRotation = BandRotation.parse(settings['rotation'] as String?, edge);
            final nextRotation = currentRotation == BandRotation.defaultFor(edge) ? BandRotation.defaultFor(value) : currentRotation;
            final next = {...settings, 'edge': value.name, 'rotation': nextRotation.name}..remove('atTop');
            _update(next);
          },
        ),
        if (edge.isVertical) ...[
          const SizedBox(height: 12),
          Text(l10n.batchEditorFooterRotation),
          const SizedBox(height: 4),
          SegmentedButton<BandRotation>(
            segments: [
              ButtonSegment(value: BandRotation.clockwise, label: Text(l10n.batchEditorFooterRotationClockwise)),
              ButtonSegment(value: BandRotation.counterclockwise, label: Text(l10n.batchEditorFooterRotationCounterclockwise)),
            ],
            selected: {rotation},
            onSelectionChanged: (values) => _update({...settings, 'rotation': values.first.name}),
          ),
        ],
        const SizedBox(height: 12),
        Text(l10n.batchEditorPercent(edge.isVertical ? l10n.batchEditorFooterBandWidth : l10n.batchEditorFooterBandHeight, band)),
        Slider(
          value: band.clamp(2, 20).toDouble(),
          min: 2,
          max: 20,
          divisions: 18,
          onChanged: (value) => _update({...settings, 'bandPercent': value.round()}..remove('bandHeightPercent')),
        ),
        Text(l10n.batchEditorPercent(l10n.batchEditorFooterTextSize, textSize)),
        Slider(
          value: textSize.clamp(20, 90).toDouble(),
          min: 20,
          max: 90,
          divisions: 14,
          onChanged: (value) => _update({...settings, 'textSizePercent': value.round()}),
        ),
        // An explicit label has no file extension to include, so the switch only
        // applies to the automatic file-name mode.
        if (text.isEmpty)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.batchEditorFooterIncludeExtension),
            subtitle: Text(l10n.batchEditorFooterIncludeExtensionDescription),
            value: includeExtension,
            onChanged: (value) => _update({...settings, 'includeExtension': value}),
          ),
      ],
    );
  }

  String _edgeLabel(AppLocalizations l10n, BandEdge edge) => switch (edge) {
    BandEdge.top => l10n.batchEditorFooterEdgeTop,
    BandEdge.bottom => l10n.batchEditorFooterEdgeBottom,
    BandEdge.left => l10n.batchEditorFooterEdgeLeft,
    BandEdge.right => l10n.batchEditorFooterEdgeRight,
  };

  Widget _buildCopyName(AppLocalizations l10n) {
    final includeExtension = _action.settings['includeExtension'] == true;
    final blankLineBetween = _action.settings['blankLineBetween'] != false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.batchEditorCopyNameIncludeExtension),
          subtitle: Text(l10n.batchEditorCopyNameIncludeExtensionDescription),
          value: includeExtension,
          onChanged: (value) => _update({..._action.settings, 'includeExtension': value}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.batchEditorCopyNameBlankLine),
          subtitle: Text(l10n.batchEditorCopyNameBlankLineDescription),
          value: blankLineBetween,
          onChanged: (value) => _update({..._action.settings, 'blankLineBetween': value}),
        ),
      ],
    );
  }

  Widget _buildFooterTrim(AppLocalizations l10n) {
    final settings = _action.settings;
    final edges = BandEdge.parseEdges(settings['edges'] ?? settings['edge']);
    final autoDetect = settings['autoDetect'] != false;
    final height = (settings['heightPercent'] as num?)?.toInt() ?? 8;
    final tolerance = (settings['tolerancePercent'] as num?)?.toInt() ?? 8;
    final maxLabelLine = ((settings['maxLabelLinePercent'] as num?)?.toInt() ?? 10).clamp(5, 40).toInt();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.batchEditorFooterTrimEdges),
        for (final edge in BandEdge.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(_edgeLabel(l10n, edge)),
            value: edges.contains(edge),
            onChanged: (value) {
              final next = {...edges};
              if (value == true) {
                next.add(edge);
              } else {
                next.remove(edge);
              }
              final nextSettings = {
                ...settings,
                'edges': [for (final item in BandEdge.values) if (next.contains(item)) item.name],
              }..remove('edge');
              _update(nextSettings);
            },
          ),
        Text(l10n.batchEditorFooterTrimEdgesDescription, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.batchEditorFooterTrimAuto),
          subtitle: Text(l10n.batchEditorFooterTrimAutoDescription),
          value: autoDetect,
          onChanged: (value) => _update({...settings, 'autoDetect': value}),
        ),
        if (autoDetect) ...[
          Text(l10n.batchEditorPercent(l10n.batchEditorFooterTrimMaxLabelLine, maxLabelLine)),
          Slider(
            value: maxLabelLine.toDouble(),
            min: 5,
            max: 40,
            divisions: 35,
            onChanged: (value) => _update({...settings, 'maxLabelLinePercent': value.round()}),
          ),
          Text(l10n.batchEditorFooterTrimMaxLabelLineDescription, style: Theme.of(context).textTheme.bodySmall),
        ],
        if (!autoDetect) ...[
          Text(l10n.batchEditorPercent(l10n.batchEditorFooterTrimHeight, height)),
          Slider(
            value: height.clamp(2, 30).toDouble(),
            min: 2,
            max: 30,
            divisions: 28,
            onChanged: (value) => _update({...settings, 'heightPercent': value.round()}),
          ),
        ],
        Text(l10n.batchEditorPercent(l10n.batchEditorFooterTrimTolerance, tolerance)),
        Slider(
          value: tolerance.clamp(0, 30).toDouble(),
          min: 0,
          max: 30,
          divisions: 30,
          onChanged: (value) => _update({...settings, 'tolerancePercent': value.round()}),
        ),
        Text(l10n.batchEditorFooterTrimToleranceDescription, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
