/// The visible-range feature's logging channel.
///
/// Kept in its own file so the model, the services and the composition root can
/// name the channel without importing the controller.
const String visibleRangeLogKey = 'log.visible_range';

/// Channels this feature owns, opened in debug builds by `Log.init`.
const List<String> visibleRangeDebugLogKeys = [visibleRangeLogKey];
