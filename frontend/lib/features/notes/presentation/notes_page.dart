import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/backend_module_page.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackendModulePage(
      title: l10n.navNotes,
      subtitle: l10n.notesSubtitle,
      icon: Icons.sticky_note_2_outlined,
      changeRequest: 'BR-05',
      capabilities: [
        BackendCapability(
          icon: Icons.edit_note_rounded,
          title: l10n.notesCapabilityEditorTitle,
          detail: l10n.notesCapabilityEditorDetail,
        ),
        BackendCapability(
          icon: Icons.folder_outlined,
          title: l10n.notesCapabilityOrganizeTitle,
          detail: l10n.notesCapabilityOrganizeDetail,
        ),
        BackendCapability(
          icon: Icons.history_rounded,
          title: l10n.notesCapabilityVersionsTitle,
          detail: l10n.notesCapabilityVersionsDetail,
        ),
      ],
    );
  }
}
