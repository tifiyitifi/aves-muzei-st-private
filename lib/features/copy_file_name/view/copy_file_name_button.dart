import 'package:aves/model/entry/entry.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/viewer/info/common.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// One-tap copy of the entry's file name in the viewer info page.
///
/// The button is rendered inline with the title value through
/// [buildCopyFileNameSpan], so the action sits next to the name it copies.
/// It copies the base name without the extension: the extension describes the
/// file type, not the name shown in that row, and matches the batch `Copy name`
/// tool.
class CopyFileNameButton extends StatelessWidget with FeedbackMixin {
  final AvesEntry entry;

  const new({
    super.key,
    required this.entry,
  });

  @override
  Widget build(BuildContext context) {
    final name = entry.fileNameWithoutExtension;
    if (name == null || name.isEmpty) return const SizedBox.shrink();

    return IconButton(
      key: const Key('copy-file-name-button'),
      icon: const Icon(AIcons.clipboard, size: 20),
      tooltip: context.l10n.viewerInfoCopyFileNameTooltip,
      // the info rows use 13px text; keep the button compact without
      // shrinking the tap target below a usable size
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      onPressed: () => _copy(context),
    );
  }

  Future<void> _copy(BuildContext context) async {
    final name = entry.fileNameWithoutExtension;
    if (name == null || name.isEmpty) return;
    final success = await appService.copyToClipboard(text: name, label: name);
    if (!context.mounted) return;
    if (success) {
      showFeedback(context, FeedbackType.info, context.l10n.viewerInfoCopyFileNameSuccess);
    } else {
      showFeedback(context, FeedbackType.warn, context.l10n.genericFailureFeedback);
    }
  }
}

/// Title value plus its inline copy button, for `InfoRowGroup.spanBuilders`.
///
/// A custom span builder replaces the default value rendering, so the Bidi
/// isolate is reproduced here to keep RTL layout identical to the other rows.
/// Values are short here; the default long-value truncation does not apply.
InfoValueSpanBuilder buildCopyFileNameSpan(AvesEntry entry) {
  return (context, key, value) => [
    TextSpan(text: '${Unicode.FSI}$value${Unicode.PDI}', style: InfoRowGroup.valueStyle),
    WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: CopyFileNameButton(entry: entry),
    ),
  ];
}
