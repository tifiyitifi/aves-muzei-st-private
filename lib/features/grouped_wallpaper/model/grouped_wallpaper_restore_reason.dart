/// Why the app should offer the grouped wallpaper back.
///
/// The platform owns the decision (it is the only side that can see the
/// wallpaper binding and the service's liveness), so the reasons travel as
/// names; the app only chooses the words.
enum GroupedWallpaperRestoreReason {
  /// Nothing to offer: the wallpaper is on both surfaces, or it is not ours.
  none,

  /// The wallpaper was in use and is gone: a dead service on a bound component,
  /// an OEM reset, or a static photo left behind by a reset.
  stopped,

  /// The service is alive but the system only draws it on one surface, so the
  /// other one keeps the wallpaper the OEM left there.
  partial;

  /// Whether a notice should be on screen.
  bool get isOffered => this != none;

  static GroupedWallpaperRestoreReason parse(Object? raw) {
    for (final reason in values) {
      if (reason.name == raw) return reason;
    }
    return none;
  }
}
