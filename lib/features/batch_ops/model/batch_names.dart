/// The file-name rule the batch clipboard tool uses.
///
/// Only a known image extension counts, so a name like `2024.05.vacation` stays
/// intact. The native side keeps the same set for the footer label and its
/// output naming; the clipboard rule lives here because the clipboard write is a
/// Dart run-level effect that never reaches the native engine.
const Set<String> batchKnownImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'heif',
  'avif',
  'jxl',
  'bmp',
  'gif',
  'tif',
  'tiff',
  'dng',
};

/// Drops one known image extension from the end, leaving every other dot.
String stripBatchKnownImageExtension(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return name;
  final extension = name.substring(dot + 1).toLowerCase();
  return batchKnownImageExtensions.contains(extension) ? name.substring(0, dot) : name;
}

/// One finished item's clipboard line, before the run joins them.
String batchClipboardName(String fileName, {required bool includeExtension}) => includeExtension ? fileName : stripBatchKnownImageExtension(fileName);
