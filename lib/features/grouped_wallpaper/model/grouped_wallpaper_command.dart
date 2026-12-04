/// A command the notification sends to the wallpaper engine.
///
/// The notification lives in Kotlin, but every change that needs a bake or a
/// database write is owned by Dart, so the two sides share these names: the
/// native action strings are exactly the enum names, and an unknown string is
/// ignored instead of failing the run.
enum GroupedWallpaperCommand {
  /// Shows the photo before the current one, when it is still known.
  previousArtwork,

  /// Shows the next queued photo. The renderer usually promotes it natively;
  /// this is the headless fallback.
  nextArtwork,

  /// Makes the next enabled group current.
  nextGroup,

  /// Makes the previous enabled group current.
  previousGroup,

  /// Locks the group on screen, as the notification's lock button asks.
  lockGroup,

  /// Re-evaluates the automatic switch rules.
  ///
  /// Sent by the native scheduler at a rule's clock boundary, and by the
  /// wallpaper service when the network changes while no app is listening. It is
  /// not a notification action: the bar never offers it.
  applyAutoSwitch;

  /// The prefix of a confirmed group selection, followed by the target group id.
  ///
  /// It is not an enum value because the command carries the selected group:
  /// the bar picks a target first and applies it once on confirm, so the id can
  /// be resolved against the committed groups instead of replaying steps.
  static const String switchGroupToPrefix = 'switchGroupTo:';

  static GroupedWallpaperCommand? tryParse(Object? value) {
    if (value is! String) return null;
    for (final command in values) {
      if (command.name == value) return command;
    }
    return null;
  }
}
