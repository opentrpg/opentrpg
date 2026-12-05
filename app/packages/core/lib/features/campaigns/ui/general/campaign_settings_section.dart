import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_controller.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/systems/system_terms_ref.dart';
import '../../../../core/theme/styled_card.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/ui/card_link.dart';
import '../../../../l10n/core_l10n.dart';
import '../../../content_packs/ui/campaign_content_packs_section.dart';
import '../../../sessions/domain/sessions_format.dart';
import '../../domain/campaign_models.dart';
import 'campaign_settings_actions.dart';
import 'campaign_settings_cards.dart';

class CampaignSettingsSection extends ConsumerWidget {
  const CampaignSettingsSection({super.key, required this.campaign});

  final CampaignDetail campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final auth = ref.watch(authControllerProvider);
    final myUserId = auth is AuthSignedIn ? auth.user.id : '';
    final isAdmin = auth is AuthSignedIn && auth.user.isAdmin;
    final role = campaign.myRole;
    final documents = CardLink(
      key: const Key('campaign-documents'),
      icon: Icons.picture_as_pdf_outlined,
      label: l10n.campaignSettingsDocuments,
      onPressed: () => context.push(AppRoutes.campaignDocuments(campaign.id)),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(campaign.name, style: AppTypography.name(theme.textTheme.headlineSmall)),
        const SizedBox(height: 4),
        Text(
          l10n.campaignSettingsMeta(
            campaign.ownerDisplayName,
            role.labelIn(l10n, ref.watchGm(context, campaign.id)),
          ),
          key: const Key('campaign-meta'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: campaign.description.trim().isEmpty
                  ? Text(
                      l10n.campaignSettingsNoDescription,
                      style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
                    )
                  : SelectableText(
                      campaign.description,
                      key: const Key('campaign-description-text'),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            key: const Key('campaign-calendar-info'),
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.campaignSettingsTimeZone(timeZoneLabel(campaign.timeZoneId))),
            subtitle: Text(
              campaign.reminderOffsetsMinutes.isEmpty
                  ? l10n.campaignSettingsNoReminders
                  : l10n.campaignSettingsReminders(
                      campaign.reminderOffsetsMinutes.map(formatOffsetBefore).join(', '),
                    ),
            ),
            trailing: role.isAtLeastDm
                ? IconButton(
                    key: const Key('campaign-calendar-settings'),
                    tooltip: l10n.campaignSettingsCalendarTooltip,
                    onPressed: () => editCampaignCalendar(context, ref, campaign),
                    icon: const Icon(Icons.tune),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        if (role.isAtLeastDm)
          CampaignContentPacksSection(campaignId: campaign.id, editable: true, links: [documents])
        else
          StyledCard(padding: const EdgeInsets.symmetric(vertical: 4), child: documents),
        CampaignManageCard(campaign: campaign, myUserId: myUserId, isAdmin: isAdmin),
        if (role.isOwner) ...[const SizedBox(height: 16), CampaignDeleteCard(campaign: campaign)],
      ],
    );
  }
}
