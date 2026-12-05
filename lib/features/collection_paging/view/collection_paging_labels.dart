import 'package:aves/features/collection_paging/engine/collection_engine.dart';
import 'package:aves/features/collection_paging/model/collection_placeholder_mode.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// Localized name of a collection engine, shared by the v1 list and the v2 surface.
String collectionEngineName(BuildContext context, CollectionEngine engine) => switch (engine) {
      CollectionEngine.legacy => context.l10n.collectionEngineLegacy,
      CollectionEngine.paged => context.l10n.collectionEnginePaged,
      CollectionEngine.auto => context.l10n.collectionEngineAuto,
    };

/// Localized description of a collection engine, shown for the non-current options.
String collectionEngineDescription(BuildContext context, CollectionEngine engine) => switch (engine) {
      CollectionEngine.auto => context.l10n.collectionEngineAutoDescription,
      _ => context.l10n.collectionEngineDescription,
    };

/// Localized name of a loading-placeholder mode.
String collectionPlaceholderModeName(BuildContext context, CollectionPlaceholderMode mode) => switch (mode) {
      .neutral => context.l10n.collectionPlaceholderModeNeutral,
      .section => context.l10n.collectionPlaceholderModeSection,
      .slot => context.l10n.collectionPlaceholderModeSlot,
    };

/// Localized description of a loading-placeholder mode, shown for the non-current options.
String collectionPlaceholderModeDescription(BuildContext context, CollectionPlaceholderMode mode) => switch (mode) {
      .neutral => context.l10n.collectionPlaceholderModeNeutralDescription,
      .section => context.l10n.collectionPlaceholderModeSectionDescription,
      .slot => context.l10n.collectionPlaceholderModeSlotDescription,
    };
