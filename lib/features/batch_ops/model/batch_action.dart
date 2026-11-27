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
  copyName('file.copyName');

  final String id;

  new(this.id);

  static BatchToolKind? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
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

/// Which edge a footer removal scans.
///
/// The value is stored by name, so a profile stays readable across builds.
enum FooterTrimEdge {
  bottom,
  top,
  both;

  static FooterTrimEdge parse(String? value) {
    for (final edge in values) {
      if (edge.name == value) return edge;
    }
    return bottom;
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

  /// Adds the filename footer.
  ///
  /// [includeExtension] is off by default: the band shows the file's stem, so
  /// `IMG_1234.jpg` reads as `IMG_1234`. Only a known image extension is
  /// dropped, so a name like `2024.05.vacation` stays intact.
  static BatchAction footer({String? text, int bandHeightPercent = 8, int textSizePercent = 55, bool atTop = false, bool includeExtension = false}) => BatchAction(
    kind: BatchToolKind.footer,
    settings: {
      if (text != null && text.isNotEmpty) 'text': text,
      'bandHeightPercent': bandHeightPercent,
      'textSizePercent': textSizePercent,
      'atTop': atTop,
      'includeExtension': includeExtension,
    },
  );

  /// Crops the solid band a filename footer left.
  ///
  /// Detection is per image by default, because a batch mixes bands of different
  /// colours and heights. [heightPercent] only applies when [autoDetect] is off,
  /// and has the same meaning as [footer]'s band height so the two are inverses.
  /// [tolerancePercent] absorbs the softening of a footer that was uploaded and
  /// saved again.
  static BatchAction footerTrim({
    FooterTrimEdge edge = FooterTrimEdge.bottom,
    bool autoDetect = true,
    int heightPercent = 8,
    int tolerancePercent = 8,
  }) => BatchAction(
    kind: BatchToolKind.footerTrim,
    settings: {
      'edge': edge.name,
      'autoDetect': autoDetect,
      'heightPercent': heightPercent,
      'tolerancePercent': tolerancePercent,
    },
  );

  static BatchAction refreshTime() => const BatchAction(kind: BatchToolKind.refreshTime, settings: {'enabled': true});

  /// Copies the source file names of the finished items to the clipboard.
  ///
  /// [includeExtension] is off by default: the copied name is the stem, so
  /// `IMG_1234.jpg` is copied as `IMG_1234`, while `2024.05.vacation` is left
  /// alone because only a known image extension counts.
  static BatchAction copyName({bool includeExtension = false}) => BatchAction(
    kind: BatchToolKind.copyName,
    settings: {'includeExtension': includeExtension},
  );
}
