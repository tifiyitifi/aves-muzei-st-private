import 'package:flutter/foundation.dart';

/// A batch tool the native engine knows how to apply.
///
/// The id is the contract with `BatchToolRegistry` on the Android side. Adding a
/// tool means adding an id here, a `BatchTool` there, and a catalog entry in the
/// view layer; nothing else in the pipeline needs to change.
enum BatchToolKind {
  recipe('refra.recipe'),
  filter('refra.filter'),
  adjust('refra.adjust'),
  rotate('refra.rotate'),
  flip('refra.flip'),
  crop('refra.crop'),
  resize('image.resize'),
  convert('image.convert'),
  footer('decorate.footer'),
  footerTrim('decorate.footer.trim'),
  refreshTime('file.time'),
  refreshSourceTime('file.timeSource'),
  copyName('file.copyName'),
  fileMove('file.move'),
  fileCopy('file.copy'),
  fileTrash('file.trash'),
  tagAdd('meta.tagAdd'),
  tagRemove('meta.tagRemove'),
  rating('meta.rating'),
  favourite('meta.favourite'),

  /// The run's destination: a sink, an album copy/move, or no output.
  ///
  /// It is the only action that describes where a file goes; the legacy
  /// `fileCopy`/`fileMove` kinds stay parseable for old presets and are
  /// normalized into this one by [normalizeBatchActions].
  output('output');

  final String id;

  new(this.id);

  static BatchToolKind? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// Where one action runs in a chain.
///
/// The native engine only applies pixel tools in one decode/encode. File
/// placement and metadata are applied afterwards by Dart, so a chain is always
/// executed in this stage order regardless of the row order the editor shows.
enum BatchActionStage {
  /// The native stage: pixel work, conversion and the refresh-time copy.
  ///
  /// This is the only stage that writes a file into the run's output folder,
  /// which is what [BatchAction.producesRunOutput] reports.
  process,

  /// Move/copy the current file (the result when the chain processed pixels,
  /// otherwise the source).
  placement,

  /// Tags, rating, favourite and the source's modification time.
  metadata,

  /// Move the source to the recycle bin, always after the other stages.
  trash,

  /// A run-level side effect, never applied per file.
  ///
  /// The controller collects the finished source names and writes them once
  /// after the item stages have settled, so this stage writes no result.
  clipboard,

  /// The run's destination.
  ///
  /// The runner reads it to build the output spec and the record plan; the
  /// per-entry action service never applies it.
  output,
}

/// What the output action does with the run's file.
///
/// A sink keeps its container's policy (record, and clean when the sink has a
/// retention rule); an album copy/move records but never cleans, because the
/// destination is the user's own album.
enum BatchOutputMode {
  sink,
  albumCopy,
  albumMove,
  none;

  static BatchOutputMode parse(String? value) => values.firstWhere((mode) => mode.name == value, orElse: () => none);

  bool get isAlbum => this == albumCopy || this == albumMove;

  bool get isMove => this == albumMove;
}

/// One configured action in a batch chain.
///
/// [settings] is the same plain map the native tool reads, so a profile is just
/// a list of these and serialization never needs a per-tool codec.
@immutable
class BatchAction {
  final BatchToolKind kind;
  final Map<String, Object?> settings;
  final bool enabled;

  const new({
    required this.kind,
    this.settings = const {},
    this.enabled = true,
  });

  /// The stage this action runs in, independent of its row order.
  BatchActionStage get stage => switch (kind) {
    .fileMove || .fileCopy => BatchActionStage.placement,
    .tagAdd || .tagRemove || .rating || .favourite || .refreshSourceTime => BatchActionStage.metadata,
    .fileTrash => BatchActionStage.trash,
    .copyName => BatchActionStage.clipboard,
    .output => BatchActionStage.output,
    .recipe ||
    .filter ||
    .adjust ||
    .rotate ||
    .flip ||
    .crop ||
    .resize ||
    .convert ||
    .footer ||
    .footerTrim ||
    .refreshTime => BatchActionStage.process,
  };

  /// Whether Dart applies this action after the native job, instead of sending
  /// it to the native tool registry.
  bool get runsInDart => stage != BatchActionStage.process;

  /// Whether this action makes the engine write a file below the run's output
  /// folder.
  ///
  /// Only the native `process` stage writes: a pixel tool, a conversion or the
  /// refresh-time copy. File placement writes elsewhere (or moves the source),
  /// metadata and trash change the source without a new result, and the
  /// clipboard tool writes no file at all.
  bool get producesRunOutput => stage == BatchActionStage.process;

  /// Whether the action has the target it needs before it can run.
  ///
  /// A row can be added before its album or tag is chosen; the editor and the
  /// run sheet keep such a row visibly disabled instead of failing mid-run.
  bool get isConfigured => switch (kind) {
    .fileMove || .fileCopy => (settings['relativePath'] as String? ?? '').trim().isNotEmpty,
    .tagAdd || .tagRemove => (settings['tag'] as String? ?? '').trim().isNotEmpty,
    .footerTrim => BandEdge.parseEdges(settings['edges'] ?? settings['edge']).isNotEmpty,
    .output => switch (outputMode) {
      BatchOutputMode.sink => outputSinkId.isNotEmpty,
      BatchOutputMode.albumCopy || BatchOutputMode.albumMove => outputRelativePath.isNotEmpty,
      BatchOutputMode.none => true,
    },
    _ => true,
  };

  /// Whether this is the run's destination action.
  bool get isOutput => kind == BatchToolKind.output;

  /// What the output action does; a non-output action is [BatchOutputMode.none].
  BatchOutputMode get outputMode => !isOutput ? BatchOutputMode.none : BatchOutputMode.parse(settings['mode'] as String?);

  /// The sink a [BatchOutputMode.sink] action writes into.
  String get outputSinkId => (settings['sinkId'] as String? ?? '').trim();

  /// The album a [BatchOutputMode.albumCopy] or [BatchOutputMode.albumMove]
  /// action writes into, as a MediaStore relative path.
  String get outputRelativePath => (settings['relativePath'] as String? ?? '').trim();

  /// Whether an album output stamps the run time instead of the source time.
  bool get outputUsesRunTime => settings['outputTime'] == 'now';

  /// Whether the output action asks the runner to write a file.
  bool get writesOutput => isOutput && enabled && outputMode != BatchOutputMode.none;

  Map<String, Object?> toToolSpec() => {'id': kind.id, 'settings': settings};

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'settings': settings,
    'enabled': enabled,
  };

  static BatchAction? tryFromJson(Map<String, Object?> json) {
    final kind = BatchToolKind.tryParse(json['kind'] as String?);
    if (kind == null) return null;
    final rawSettings = json['settings'];
    final settings = rawSettings is Map ? rawSettings.map((key, value) => MapEntry(key.toString(), value)) : <String, Object?>{};
    return BatchAction(kind: kind, settings: settings, enabled: json['enabled'] != false);
  }

  BatchAction copyWith({Map<String, Object?>? settings, bool? enabled}) => BatchAction(
    kind: kind,
    settings: settings ?? this.settings,
    enabled: enabled ?? this.enabled,
  );
}

/// Moves one entry to the index Flutter's `onReorderItem` already adjusted.
///
/// Kept in the model so the ordering rule has a host test: a long-press drag in
/// the run sheet and in the preset editor must produce the same chain order.
void reorderBatchItems<T>(List<T> items, int oldIndex, int newIndex) {
  final item = items.removeAt(oldIndex);
  items.insert(newIndex, item);
}

/// Which edge a filename band is added to or removed from.
///
/// The value is stored by name, so a profile stays readable across builds. The
/// old single `edge` value (`bottom`/`top`/`both`) and the older `atTop` boolean
/// are still parsed by [parse] and [parseEdges].
enum BandEdge {
  top,
  bottom,
  left,
  right;

  bool get isVertical => this == left || this == right;

  static BandEdge? tryParse(String? value) {
    for (final edge in values) {
      if (edge.name == value) return edge;
    }
    return null;
  }

  static BandEdge parse(String? value, {bool atTop = false}) => tryParse(value) ?? (atTop ? top : bottom);

  /// Reads the current `edges` list and the older single `edge` value.
  ///
  /// `both` was the only multi-edge value before the four-edge selector, so it
  /// maps to top+bottom. An explicit empty list stays empty: the editor uses
  /// that to leave the action disabled instead of silently cropping the bottom.
  static Set<BandEdge> parseEdges(Object? value) {
    if (value == null) return {bottom};
    if (value is List) {
      final edges = <BandEdge>{};
      for (final item in value) {
        final edge = tryParse(item?.toString());
        if (edge != null) edges.add(edge);
      }
      return edges;
    }
    final raw = value.toString().toLowerCase();
    if (raw == 'both') return {top, bottom};
    final edge = tryParse(raw);
    return edge == null ? {bottom} : {edge};
  }
}

/// How a side band rotates its label. Top/bottom ignore it.
///
/// The defaults are left counterclockwise (reads bottom to top) and right
/// clockwise (reads top to bottom); the editor lets either side flip.
enum BandRotation {
  clockwise,
  counterclockwise;

  static BandRotation defaultFor(BandEdge edge) => edge == BandEdge.left ? counterclockwise : clockwise;

  static BandRotation parse(String? value, BandEdge edge) {
    for (final rotation in values) {
      if (rotation.name == value) return rotation;
    }
    return defaultFor(edge);
  }
}

/// Factories for the actions the run sheet can add.
abstract final class BatchActions {
  static BatchAction recipe(List<Map<String, Object?>> ops) => BatchAction(kind: BatchToolKind.recipe, settings: {'ops': ops});

  static BatchAction filter(String name, {double intensity = 1}) => BatchAction(kind: BatchToolKind.filter, settings: {'name': name, 'intensity': intensity});

  static BatchAction adjust(String name, {double value = 0}) => BatchAction(kind: BatchToolKind.adjust, settings: {'name': name, 'value': value});

  static BatchAction rotate({double angle = 90}) => BatchAction(kind: BatchToolKind.rotate, settings: {'angle': angle});

  static BatchAction flip({bool horizontal = true}) => BatchAction(kind: BatchToolKind.flip, settings: {'horizontal': horizontal});

  static BatchAction crop({double left = 0, double top = 0, double right = 1, double bottom = 1}) => BatchAction(
    kind: BatchToolKind.crop,
    settings: {
      'rect': [left, top, right, bottom],
    },
  );

  static BatchAction resize({int? maxLongEdge, int? percent}) => BatchAction(
    kind: BatchToolKind.resize,
    settings: {'maxLongEdge': maxLongEdge, 'percent': percent},
  );

  static BatchAction convert({String format = 'keep', int quality = 100}) => BatchAction(kind: BatchToolKind.convert, settings: {'format': format, 'quality': quality});

  /// Adds the filename band at [edge].
  ///
  /// [includeExtension] is off by default: the band shows the file's stem, so
  /// `IMG_1234.jpg` reads as `IMG_1234`. Only a known image extension is
  /// dropped, so a name like `2024.05.vacation` stays intact.
  ///
  /// [rotation] only matters for left/right, where the label is rotated 90°.
  /// When omitted, the side defaults are left counterclockwise and right
  /// clockwise.
  static BatchAction footer({
    String? text,
    int bandPercent = 8,
    int textSizePercent = 55,
    BandEdge edge = BandEdge.bottom,
    BandRotation? rotation,
    bool includeExtension = false,
  }) => BatchAction(
    kind: BatchToolKind.footer,
    settings: {
      if (text != null && text.isNotEmpty) 'text': text,
      'bandPercent': bandPercent,
      'textSizePercent': textSizePercent,
      'edge': edge.name,
      'rotation': (rotation ?? BandRotation.defaultFor(edge)).name,
      'includeExtension': includeExtension,
    },
  );

  /// Crops the solid bands a filename band left.
  ///
  /// Detection is per image by default, because a batch mixes bands of different
  /// colours, heights and edges. [heightPercent] only applies when [autoDetect]
  /// is off, and has the same meaning as [footer]'s band thickness so the two
  /// are inverses. [tolerancePercent] absorbs the softening of a band that was
  /// uploaded and saved again. [maxLabelLinePercent] is the tallest a single
  /// line of the label may be: several lines up to that height are one label,
  /// while a taller block is read as the picture that ends the band.
  static BatchAction footerTrim({
    Set<BandEdge> edges = const {BandEdge.bottom},
    bool autoDetect = true,
    int heightPercent = 8,
    int tolerancePercent = 8,
    int maxLabelLinePercent = 10,
  }) => BatchAction(
    kind: BatchToolKind.footerTrim,
    settings: {
      'edges': [for (final edge in BandEdge.values) if (edges.contains(edge)) edge.name],
      'autoDetect': autoDetect,
      'heightPercent': heightPercent,
      'tolerancePercent': tolerancePercent,
      'maxLabelLinePercent': maxLabelLinePercent,
    },
  );

  static BatchAction refreshTime() => const BatchAction(kind: BatchToolKind.refreshTime, settings: {'enabled': true});

  /// Updates the source file's modification time without writing a copy.
  ///
  /// Other apps that sort by "last modified" then show the original as new.
  /// The capture time and the pixels are untouched, and a run with this action
  /// and the `none` sink writes no result and records no row.
  static BatchAction refreshSourceTime() => const BatchAction(kind: BatchToolKind.refreshSourceTime, settings: {'enabled': true});

  /// Copies the source file names of the finished items to the clipboard.
  ///
  /// A run-level effect, not a pipeline tool: it never writes a file, so a
  /// chain whose only action is this one leaves the results folder untouched.
  ///
  /// [includeExtension] is off by default: the copied name is the stem, so
  /// `IMG_1234.jpg` is copied as `IMG_1234`, while `2024.05.vacation` is left
  /// alone because only a known image extension counts.
  ///
  /// [blankLineBetween] is on by default: a multi-item list reads as one block
  /// per name instead of a dense column. It only separates names; a single name
  /// has no trailing blank line.
  static BatchAction copyName({bool includeExtension = false, bool blankLineBetween = true}) => BatchAction(
    kind: BatchToolKind.copyName,
    settings: {
      'includeExtension': includeExtension,
      'blankLineBetween': blankLineBetween,
    },
  );

  /// Moves the current file to [relativePath] (a MediaStore relative path such
  /// as `Pictures/aves_triage/1`).
  static BatchAction moveTo(String relativePath) => BatchAction(
    kind: BatchToolKind.fileMove,
    settings: {'relativePath': relativePath},
  );

  /// Copies the current file to [relativePath].
  static BatchAction copyTo(String relativePath) => BatchAction(
    kind: BatchToolKind.fileCopy,
    settings: {'relativePath': relativePath},
  );

  /// Moves the source to the recycle bin. Only offered when the bin is enabled.
  static BatchAction trash() => const BatchAction(kind: BatchToolKind.fileTrash, settings: {'enabled': true});

  static BatchAction addTag(String tag) => BatchAction(kind: BatchToolKind.tagAdd, settings: {'tag': tag});

  static BatchAction removeTag(String tag) => BatchAction(kind: BatchToolKind.tagRemove, settings: {'tag': tag});

  static BatchAction setRating(int? rating) => BatchAction(
    kind: BatchToolKind.rating,
    settings: {'rating': ?rating},
  );

  static BatchAction setFavourite(bool value) => BatchAction(kind: BatchToolKind.favourite, settings: {'value': value});

  /// Writes the run's output into [sinkId].
  static BatchAction outputSink(String sinkId) => BatchAction(kind: BatchToolKind.output, settings: {'mode': BatchOutputMode.sink.name, 'sinkId': sinkId});

  /// Copies the current file into the album at [relativePath].
  ///
  /// [useRunTime] is off by default: an album copy is an archive, so it keeps
  /// the source's modification time unless the user asks for a fresh one.
  static BatchAction outputAlbumCopy(String relativePath, {bool useRunTime = false}) => BatchAction(
    kind: BatchToolKind.output,
    settings: {'mode': BatchOutputMode.albumCopy.name, 'relativePath': relativePath, 'outputTime': useRunTime ? 'now' : 'source'},
  );

  /// Moves the current file into the album at [relativePath].
  static BatchAction outputAlbumMove(String relativePath) => BatchAction(
    kind: BatchToolKind.output,
    settings: {'mode': BatchOutputMode.albumMove.name, 'relativePath': relativePath, 'outputTime': 'source'},
  );

  /// Writes no file; the chain only changes the source or the clipboard.
  static BatchAction outputNone() => BatchAction(kind: BatchToolKind.output, settings: {'mode': BatchOutputMode.none.name});
}

/// Rewrites a legacy chain's `fileCopy`/`fileMove` into the one output action.
///
/// Old presets stored placement as a tool of its own. The editor and the runner
/// now have a single destination action, so decoding folds the first placement
/// into [BatchToolKind.output] and drops the rest. A chain that already has an
/// output action is left alone.
List<BatchAction> normalizeBatchActions(List<BatchAction> actions) {
  if (actions.any((action) => action.isOutput)) return actions;
  BatchAction? placement;
  for (final action in actions) {
    if (action.kind == BatchToolKind.fileCopy || action.kind == BatchToolKind.fileMove) {
      placement = action;
      break;
    }
  }
  if (placement == null) return actions;
  final relativePath = (placement.settings['relativePath'] as String? ?? '').trim();
  final output = placement.kind == BatchToolKind.fileMove ? BatchActions.outputAlbumMove(relativePath) : BatchActions.outputAlbumCopy(relativePath);
  return [
    for (final action in actions)
      if (action.kind != BatchToolKind.fileCopy && action.kind != BatchToolKind.fileMove) action,
    output,
  ];
}
