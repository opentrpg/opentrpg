using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Items;

namespace OpenTrpg.Core.Application.Items;

public sealed class ShopEventPublisher(ICampaignNotifier notifier, ICampaignRepository campaigns, IDateTimeProvider clock)
{
    public Task UpdatedAsync(Shop shop, CancellationToken cancellationToken, bool wasOpen = false) =>
        notifier.NotifyVisibleAsync(
            campaigns,
            new CampaignEvent(CampaignEventTypes.ShopUpdated, shop.CampaignId, null, shop.Id, clock.UtcNow),
            wasOpen || shop.IsOpen,
            cancellationToken);
}
