using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Content;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Abstractions;
using Microsoft.EntityFrameworkCore;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task Characters_created_given_a_portrait_or_deleted_reach_who_can_list_them()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);

        var draft = await s.Player.CreateCharacterAsync(s.CampaignId, "Borrador");
        AssertUsers(Take(s.CampaignId, CampaignEventTypes.CharacterUpdated), draft.Id, s.Owner.Id, s.Dm.Id, s.Player.Id);

        var portrait = await s.Player.Client.PatchAsJsonAsync($"/api/v1/characters/{draft.Id}/portrait", new { fileId = (Guid?)null });
        Assert.Equal(HttpStatusCode.OK, portrait.StatusCode);
        AssertUsers(Take(s.CampaignId, CampaignEventTypes.CharacterUpdated), draft.Id, s.Owner.Id, s.Dm.Id, s.Player.Id);

        var npc = await s.Dm.Client.PostAsJsonAsync($"{s.Url}/characters", new { name = "Escudero", ownerUserId = (Guid?)null });
        Assert.Equal(HttpStatusCode.Created, npc.StatusCode);
        var npcEvents = Take(s.CampaignId, CampaignEventTypes.CharacterUpdated);
        AssertUsers(npcEvents, npcEvents[0].Event.CharacterId!.Value, s.Owner.Id, s.Dm.Id);

        await factory.WithDbAsync(async db =>
        {
            (await db.Characters.SingleAsync(c => c.Id == draft.Id)).Activate(DateTimeOffset.UtcNow);
            await db.SaveChangesAsync();
        });
        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"/api/v1/characters/{draft.Id}/portrait", new { fileId = (Guid?)null })).StatusCode);
        var active = Assert.Single(Take(s.CampaignId, CampaignEventTypes.CharacterUpdated));
        Assert.Equal((null, (Guid?)draft.Id), (active.UserId, active.Event.CharacterId));

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"/api/v1/characters/{draft.Id}")).StatusCode);
        var deleted = Assert.Single(Take(s.CampaignId, CampaignEventTypes.CharacterUpdated));
        Assert.Equal((null, (Guid?)draft.Id), (deleted.UserId, deleted.Event.CharacterId));
    }

    private static void AssertUsers(IReadOnlyList<RecordedEvent> events, Guid characterId, params Guid[] users)
    {
        Assert.Equal(users.Order(), events.Select(e => e.UserId!.Value).Order());
        Assert.All(events, e => Assert.Equal(characterId, e.Event.CharacterId));
    }
}
