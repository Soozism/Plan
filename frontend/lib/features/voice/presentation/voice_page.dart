import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/backend_module_page.dart';

class VoicePage extends StatelessWidget {
  const VoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackendModulePage(
      title: l10n.navVoice,
      subtitle: l10n.voiceSubtitle,
      icon: Icons.mic_none_outlined,
      changeRequest: 'BR-09',
      capabilities: [
        BackendCapability(
          icon: Icons.mic_rounded,
          title: l10n.voiceCapabilityCaptureTitle,
          detail: l10n.voiceCapabilityCaptureDetail,
        ),
        BackendCapability(
          icon: Icons.subtitles_outlined,
          title: l10n.voiceCapabilityTranscribeTitle,
          detail: l10n.voiceCapabilityTranscribeDetail,
        ),
        BackendCapability(
          icon: Icons.fact_check_outlined,
          title: l10n.voiceCapabilityCommandsTitle,
          detail: l10n.voiceCapabilityCommandsDetail,
        ),
      ],
    );
  }
}
