import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/backend_module_page.dart';

class AiAssistantPage extends StatelessWidget {
  const AiAssistantPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackendModulePage(
      title: l10n.navAi,
      subtitle: l10n.aiAssistantSubtitle,
      icon: Icons.auto_awesome_outlined,
      changeRequest: 'BR-08',
      capabilities: [
        BackendCapability(
          icon: Icons.forum_outlined,
          title: l10n.aiAssistantCapabilityConversationsTitle,
          detail: l10n.aiAssistantCapabilityConversationsDetail,
        ),
        BackendCapability(
          icon: Icons.stream_rounded,
          title: l10n.aiAssistantCapabilityStreamingTitle,
          detail: l10n.aiAssistantCapabilityStreamingDetail,
        ),
        BackendCapability(
          icon: Icons.account_tree_outlined,
          title: l10n.aiAssistantCapabilityToolsTitle,
          detail: l10n.aiAssistantCapabilityToolsDetail,
        ),
      ],
    );
  }
}
