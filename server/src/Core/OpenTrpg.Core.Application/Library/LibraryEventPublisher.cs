using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;

namespace OpenTrpg.Core.Application.Library;

public sealed class LibraryEventPublisher(ICampaignNotifier notifier, ICampaignRepository campaigns, IDateTimeProvider clock)
{
    public async Task DocumentAsync(Guid documentId, CancellationToken cancellationToken)
    {
        foreach (var campaignId in await campaigns.ListCampaignIdsAsync(cancellationToken: cancellationToken))
        {
            await RecommendationAsync(campaignId, documentId, cancellationToken);
        }
    }

    public Task RecommendationAsync(Guid campaignId, Guid documentId, CancellationToken cancellationToken) =>
        notifier.NotifyAsync(new CampaignEvent(CampaignEventTypes.LibraryUpdated, campaignId, null, documentId, clock.UtcNow), cancellationToken);
}
