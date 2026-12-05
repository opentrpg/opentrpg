using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.Files;
using OpenTrpg.Core.Domain.Campaigns;

namespace OpenTrpg.Core.Application.Campaigns;

public sealed class DeleteCampaignHandler(
    ICampaignAccess access,
    ICampaignRepository campaigns,
    IFileRepository files,
    FileCleanup cleanup,
    IUnitOfWork unitOfWork,
    IRealtimeConnections realtime,
    ICampaignNotifier notifier,
    IDateTimeProvider clock)
{
    public async Task HandleAsync(Guid currentUserId, Guid campaignId, CancellationToken cancellationToken = default)
    {
        await access.RequireAsync(campaignId, currentUserId, CampaignRole.Owner, cancellationToken);

        var campaign = await campaigns.GetWithMembersAsync(campaignId, cancellationToken) ?? throw CampaignErrors.CampaignNotFound();
        var members = campaign.Members.Select(m => m.UserId).ToList();
        var storedPaths = await files.ListStoragePathsByCampaignAsync(campaignId, cancellationToken);
        campaigns.Remove(campaign);
        await unitOfWork.SaveChangesAsync(cancellationToken);

        foreach (var userId in members)
        {
            await realtime.RemoveFromCampaignAsync(userId, campaignId, cancellationToken);
        }

        await notifier.NotifyUsersAsync(members, new CampaignEvent(CampaignEventTypes.CampaignDeleted, campaignId, null, null, clock.UtcNow), cancellationToken);
        await cleanup.DeleteFromDiskAsync(storedPaths);
    }
}
