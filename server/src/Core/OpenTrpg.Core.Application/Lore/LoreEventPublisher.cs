using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Common;
using OpenTrpg.Core.Domain.Lore;

namespace OpenTrpg.Core.Application.Lore;

public sealed class LoreEventPublisher(ICampaignNotifier notifier, ICampaignRepository campaigns, IDateTimeProvider clock)
{
    public Task UpdatedAsync(LoreEntry entry, CancellationToken cancellationToken, bool playersSaw = false) =>
        notifier.NotifyVisibleAsync(
            campaigns,
            new CampaignEvent(CampaignEventTypes.LoreUpdated, entry.CampaignId, null, entry.Id, clock.UtcNow),
            playersSaw || entry.Visibility == ContentVisibility.Players,
            cancellationToken);
}
