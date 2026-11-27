import 'dart:async';

import 'package:aves/features/batch_ops/view/batch_settings_page.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/view/triage_labels.dart';
import 'package:aves/features/triage/view/triage_pad_editor_page.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/divider.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the triage wheels and chooses the default one.
///
/// Editing a pad opens `TriagePadEditorPage`, which is also what the wheel's
/// settings button opens: the pad itself is never behind a second list.
class TriageSettingsPage extends StatefulWidget {
  static const routeName = '/settings/triage';

  const new({super.key});

  @override
  State<TriageSettingsPage> createState() => _TriageSettingsPageState();
}

class _TriageSettingsPageState extends State<TriageSettingsPage> {
  static const _service = TriagePadService();

  List<TriagePad>? _pads;
  String? _defaultPadId;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final pad = await _service.ensureSeeded();
    final pads = await _service.pads();
    final defaultId = await _service.defaultPadId();
    if (!mounted) return;
    setState(() {
      _pads = pads;
      _defaultPadId = defaultId.isEmpty ? pad.id : defaultId;
    });
  }

  Future<void> _openEditor(TriagePad? pad) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(name: TriagePadEditorPage.routeName),
        builder: (_) => pad == null ? const TriagePadEditorPage.create() : TriagePadEditorPage(pad: pad),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openBatchSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchSettingsPage.routeName),
        builder: (_) => const BatchSettingsPage(),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _setDefault(TriagePad pad) async {
    await _service.setDefaultPad(pad.id);
    if (mounted) await _load();
  }

  Future<void> _delete(TriagePad pad) async {
    final pads = _pads;
    if (pads == null) return;
    if (pads.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.triageSettingsDeleteLastPad)));
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.triageSettingsDeletePadTitle),
        content: Text(l10n.triageSettingsDeletePadBody(triagePadName(context, pad))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _service.deletePad(pad.id);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pads = _pads;
    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.settingsTriagePageTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(_openEditor(null)),
        icon: const Icon(AIcons.add),
        label: Text(l10n.triageSettingsAddPad),
      ),
      body: pads == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(l10n.settingsTriageExplanation, style: Theme.of(context).textTheme.bodyMedium),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Text(l10n.settingsTriageOpenViewerHint, style: Theme.of(context).textTheme.bodySmall),
                ),
                const ThinDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: Text(l10n.triageSettingsPadsSection, style: Theme.of(context).textTheme.titleSmall),
                ),
                ...pads.map((pad) => _buildPadTile(context, pad)),
                ListTile(
                  leading: const Icon(AIcons.settings),
                  title: Text(l10n.triageSettingsManagePresets),
                  subtitle: Text(l10n.triageSettingsPresetsHint),
                  onTap: () => unawaited(_openBatchSettings()),
                ),
                const ThinDivider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(l10n.triageSettingsAnchorHint, style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
    );
  }

  Widget _buildPadTile(BuildContext context, TriagePad pad) {
    final l10n = context.l10n;
    final isDefault = pad.id == _defaultPadId;
    return ListTile(
      leading: Icon(isDefault ? AIcons.checked : AIcons.sort),
      title: Text(triagePadName(context, pad)),
      subtitle: Text(l10n.triageSettingsButtonCount(pad.buttonCount)),
      onTap: () => unawaited(_openEditor(pad)),
      trailing: PopupMenuButton<_PadAction>(
        onSelected: (action) {
          switch (action) {
            case .edit:
              unawaited(_openEditor(pad));
            case .setDefault:
              unawaited(_setDefault(pad));
            case .delete:
              unawaited(_delete(pad));
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: _PadAction.edit, child: Text(l10n.triageSettingsEditPad)),
          if (!isDefault) PopupMenuItem(value: _PadAction.setDefault, child: Text(l10n.triageSettingsSetDefault)),
          PopupMenuItem(value: _PadAction.delete, child: Text(l10n.triageSettingsDeletePad)),
        ],
      ),
    );
  }
}

enum _PadAction { edit, setDefault, delete }
