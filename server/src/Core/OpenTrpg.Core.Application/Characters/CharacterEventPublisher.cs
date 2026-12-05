using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Characters;

namespace OpenTrpg.Core.Application.Characters;

public sealed class CharacterEventPublisher(ICampaignNotifier notifier, ICampaignRepository campaigns, IDateTimeProvider clock)
{
    public Task UpdatedAsync(Character character, CancellationToken cancellationToken)
    {
        var e = new CampaignEvent(CampaignEventTypes.CharacterUpdated, character.CampaignId, character.Id, null, clock.UtcNow);
        return character.IsPlayerCharacter && character.Status == CharacterStatus.Active
            ? notifier.NotifyAsync(e, cancellationToken)
            : notifier.NotifyDmsAndAsync(campaigns, character.OwnerUserId is { } owner ? [owner] : [], e, cancellationToken);
    }
}
