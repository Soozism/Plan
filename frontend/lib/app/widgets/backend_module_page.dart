import 'package:material_ui/material_ui.dart';

import '../../app/localization/generated/app_localizations.dart';
import '../../core/design_system/components/async_region.dart';
import '../../core/design_system/components/surfaces.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';

/// One row in [BackendModulePage]: what the module will let the user do.
class BackendCapability {
  const BackendCapability(
      {required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;
}

/// Honest state for routes whose backend module is still an empty stub.
/// It makes no requests, has no pretend-working actions and never fakes data.
class BackendModulePage extends StatelessWidget {
  const BackendModulePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.changeRequest,
    required this.capabilities,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String changeRequest;
  final List<BackendCapability> capabilities;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PageHeader(
          title: title,
          subtitle: subtitle,
          leading: Container(
            width: 32,
            height: 32,
            decoration:
                BoxDecoration(color: c.accentSubtle, borderRadius: Radii.allMd),
            child: Icon(icon, size: 18, color: c.accentText),
          ),
          actions: [
            AppBadge(
                label: l10n.backendModuleBlocked,
                tone: BadgeTone.warning,
                dot: true),
          ],
        ),
        const SizedBox(height: Space.lg),
        BackendDependencyNotice(
          capability: title,
          detail: l10n.backendModuleNoticeDetail(title, changeRequest),
        ),
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.backendModuleCapabilitiesTitle,
          flush: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < capabilities.length; i++) ...[
                if (i > 0) Divider(height: 1, color: c.divider),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Space.lg, vertical: Space.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                            color: c.surfaceSunken, borderRadius: Radii.allMd),
                        child: Icon(capabilities[i].icon,
                            size: 15, color: c.textSecondary),
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(capabilities[i].title, style: t.heading),
                            const SizedBox(height: Space.xxs),
                            Text(capabilities[i].detail,
                                style: t.bodySecondary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.backendModuleChangeRequestTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppBadge(
                  label: changeRequest,
                  tone: BadgeTone.info,
                  icon: Icons.link_rounded),
              const SizedBox(height: Space.sm),
              Text(l10n.backendModuleChangeRequestBody(changeRequest),
                  style: t.bodySecondary),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}
