import 'dart:async';

import 'package:aves/app_mode.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/catalog.dart';
import 'package:aves/model/entry/extensions/location.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/action_mixins/entry_editor.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/action_mixins/permission_aware.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

mixin SingleEntryEditorMixin on FeedbackMixin, PermissionAwareMixin, EntryEditorMixin {
  bool _isMainMode(BuildContext context) => context.read<ValueNotifier<AppMode>>().value == .main;

  /// Applies [applyOp] to one entry and refreshes the collections it affects.
  ///
  /// Returns whether the operation reported a change. [quiet] suppresses the
  /// generic snackbar so a sorting session can advance without a toast per file;
  /// permission and failure handling are unchanged.
  Future<bool> edit(
    BuildContext context,
    AvesEntry targetEntry,
    Future<Set<EntryDataType>> Function() applyOp, {
    bool shouldCheckUndatedItems = true,
    bool quiet = false,
  }) async {
    if (!await checkStoragePermission(context, {targetEntry})) return false;

    if (shouldCheckUndatedItems && !await checkUndatedItems(context, {targetEntry})) return false;

    // check before applying, because it relies on provider
    // but the widget tree may be disposed if the user navigated away
    final isMainMode = _isMainMode(context);

    final l10n = context.l10n;
    final source = context.read<CollectionSource?>();
    source?.pauseMonitoring();

    String? obsoleteCountryCode = targetEntry.addressDetails?.countryCode;
    String? obsoleteStateCode = targetEntry.addressDetails?.stateCode;
    Set<String> obsoleteTags = targetEntry.tags;

    final dataTypes = await applyOp();
    final success = dataTypes.isNotEmpty;
    try {
      if (success) {
        if (isMainMode && source != null) {
          // we need to wait entry refreshing, as some fields like file size
          // may be modified, and are essential for further chained edits
          await source.refreshEntries({targetEntry}, dataTypes);

          // invalidate filters derived from values before edition
          // this invalidation must happen after the source is refreshed,
          // otherwise filter chips may eagerly rebuild in between with the old state
          if (obsoleteCountryCode != null) {
            source.invalidateCountryFilterSummary(countryCodes: {obsoleteCountryCode});
          }
          if (obsoleteStateCode != null) {
            source.invalidateStateFilterSummary(stateCodes: {obsoleteStateCode});
          }
          if (obsoleteTags.isNotEmpty) {
            source.invalidateTagFilterSummary(tags: obsoleteTags);
          }
        } else {
          const background = false;
          const persist = false;
          await targetEntry.refresh(background: background, persist: persist, dataTypes: dataTypes);
          await targetEntry.catalog(background: background, force: dataTypes.contains(EntryDataType.catalog), persistSourceFields: persist);
          await targetEntry.locate(
            background: background,
            force: dataTypes.contains(EntryDataType.address),
            geocoderLocale: settings.avesLocale,
          );
        }
        if (!quiet) showFeedback(context, FeedbackType.info, l10n.genericSuccessFeedback);
      } else {
        if (!quiet) showFeedback(context, FeedbackType.warn, l10n.genericFailureFeedback);
      }
    } catch (error, stack) {
      await reportService.recordError(error, stack);
      return false;
    } finally {
      source?.resumeMonitoring();
    }
    return success;
  }
}
