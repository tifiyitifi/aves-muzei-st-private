/// `SharedPreferences` keys owned by fork slices.
///
/// They ride in the same file as the legacy (v1) settings but are session,
/// engine or one-time state rather than user settings. They must stay out of an
/// export, must survive a settings reset, and must not be copied into the v2
/// `settingsValues` table by the one-time seed: the fork slice that owns them is
/// still the authority.
abstract final class ForkPrefKeys {
  /// Prefixes are enough because every fork slice namespaces its keys.
  static const List<String> _prefixes = [
    'session_restore.',
    'browse_only.',
    'media_ops.',
    'collection_paging.',
    'muzei_wallpaper.',
    'nav_drawer.',
    'batch.',
    'wallpaper.',
    'triage.',
  ];

  static bool isForkInternalKey(String key) => _prefixes.any(key.startsWith);
}
