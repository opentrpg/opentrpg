import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/components.dart';
import '../../../../core/theme/style_widgets.dart';
import '../../../../core/ui/offline_widgets.dart';
import '../../../../l10n/core_l10n.dart';
import '../../data/campaigns_controller.dart';
import '../../domain/campaign_models.dart';
import '../campaign_archive_ui.dart';
import 'campaign_settings_actions.dart';

class CampaignEditAction extends ConsumerWidget {
  const CampaignEditAction({super.key, required this.campaignId});

  final String campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaign = ref.watch(campaignDetailControllerProvider(campaignId)).value;
    if (campaign == null || !campaign.myRole.isAtLeastDm) return const SizedBox.shrink();
    return OfflineAware(
      builder: (context, canWrite) => IconButton(
        key: const Key('campaign-edit'),
        tooltip: context.l10n.campaignSettingsEdit,
        onPressed: !canWrite ? null : () => editCampaign(context, ref, campaign),
        icon: const Icon(Icons.edit_outlined),
      ),
    );
  }
}

class CampaignManageCard extends ConsumerWidget {
  const CampaignManageCard({
    super.key,
    required this.campaign,
    required this.myUserId,
    required this.isAdmin,
  });

  final CampaignDetail campaign;
  final String myUserId;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final owner = campaign.myRole.isOwner;
    return Column(
      key: const Key('campaign-manage'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.campaignSettingsSectionCampaign),
        StyledCard(
          child: Column(
            children: [
              if (owner || isAdmin)
                OfflineAware(
                  builder: (context, canWrite) => ListTile(
                    key: const Key('campaign-export'),
                    enabled: canWrite,
                    leading: const Icon(Icons.file_download_outlined),
                    title: Text(l10n.campaignSettingsExport),
                    subtitle: Text(l10n.campaignSettingsExportHint),
                    onTap: () => exportCampaignArchive(context, ref, campaign),
                  ),
                ),
              if (owner)
                ListTile(
                  key: const Key('campaign-transfer'),
                  leading: const Icon(Icons.swap_horiz),
                  title: Text(l10n.campaignSettingsTransfer),
                  subtitle: Text(l10n.campaignSettingsTransferHint),
                  onTap: () => transferCampaign(context, ref, campaign, myUserId),
                )
              else
                ListTile(
                  key: const Key('campaign-leave'),
                  leading: const Icon(Icons.logout),
                  title: Text(l10n.campaignSettingsLeave),
                  subtitle: Text(l10n.campaignSettingsLeaveHint),
                  onTap: () => leaveCampaign(context, ref, campaign),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class CampaignDeleteCard extends ConsumerWidget {
  const CampaignDeleteCard({super.key, required this.campaign});

  final CampaignDetail campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final danger = Theme.of(context).colorScheme.error;
    return StyledCard(
      key: const Key('campaign-danger'),
      child: ListTile(
        key: const Key('campaign-delete'),
        leading: Icon(Icons.delete_outline, color: danger),
        title: Text(l10n.campaignSettingsDelete, style: TextStyle(color: danger)),
        subtitle: Text(l10n.campaignSettingsDeleteHint),
        onTap: () => deleteCampaign(context, ref, campaign),
      ),
    );
  }
}
