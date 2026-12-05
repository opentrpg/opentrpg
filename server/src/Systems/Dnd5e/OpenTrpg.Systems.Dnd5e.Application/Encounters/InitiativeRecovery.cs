using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Domain.Rules;
using OpenTrpg.Systems.Dnd5e.Domain.Characters;
using OpenTrpg.Systems.Dnd5e.Domain.Encounters;

namespace OpenTrpg.Systems.Dnd5e.Application.Encounters;

public sealed class InitiativeRecovery(IDiceRoller dice, ICampaignNotifier notifier)
{
    public static Guid? Starting(EncounterCombatant combatant, int? initiative) =>
        combatant.Initiative is null && initiative is not null ? combatant.CharacterId : null;

    public bool Recover(Dnd5eCharacter? character, DateTimeOffset now) =>
        character is not null && character.RechargeOnInitiative(now, dice) > 0;

    public async Task NotifyAsync(Guid campaignId, IEnumerable<Guid> characterIds, DateTimeOffset now, CancellationToken cancellationToken)
    {
        foreach (var id in characterIds)
        {
            await notifier.CharacterUpdatedAsync(campaignId, id, now, cancellationToken);
        }
    }
}
