using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Campaigns;

namespace OpenTrpg.Core.Application.Abstractions;

public static class CampaignNotifierDms
{
    public static async Task NotifyDmsAsync(this ICampaignNotifier notifier, ICampaignRepository campaigns, CampaignEvent e, CancellationToken cancellationToken = default) =>
        await notifier.NotifyUsersAsync(await DmIdsAsync(campaigns, e.CampaignId, cancellationToken), e, cancellationToken);

    public static async Task NotifyDmsAndAsync(this ICampaignNotifier notifier, ICampaignRepository campaigns, IEnumerable<Guid> users, CampaignEvent e, CancellationToken cancellationToken = default) =>
        await notifier.NotifyUsersAsync([.. (await DmIdsAsync(campaigns, e.CampaignId, cancellationToken)).Union(users)], e, cancellationToken);

    public static async Task<List<Guid>> DmIdsAsync(ICampaignRepository campaigns, Guid campaignId, CancellationToken cancellationToken) =>
        (await campaigns.ListMembersAsync(campaignId, cancellationToken))
            .Where(m => Enum.TryParse<CampaignRole>(m.Role, out var role) && role.IsAtLeast(CampaignRole.DM))
            .Select(m => m.UserId)
            .ToList();

    public static Task NotifyVisibleAsync(this ICampaignNotifier notifier, ICampaignRepository campaigns, CampaignEvent e, bool playersSee, CancellationToken cancellationToken = default) =>
        playersSee ? notifier.NotifyAsync(e, cancellationToken) : notifier.NotifyDmsAsync(campaigns, e, cancellationToken);
}
