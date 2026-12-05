using System.Net.Http.Json;
using System.Text.Json.Nodes;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Api.Tests.Realtime;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.Party;

public partial class EncounterEndpointsTests
{
    [Fact]
    public async Task Setting_the_initiative_recovers_the_initiative_resources_and_tells_the_table()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var hero = await ItemTestHelpers.ActiveFighterAsync(s.Player, s.Dm, s.CampaignId, "Héroe");
        var surge = await SpentResourceAsync(s.Player, hero.Id, "Initiative");
        var daily = await SpentResourceAsync(s.Player, hero.Id, "LongRest");
        var fight = await AddAsync(s.Dm, s.CampaignId, new { characterId = hero.Id });
        var mine = Single(fight);
        await using var table = await HubEventRecorder.ConnectAsync(factory, s.Dm);
        await table.JoinAsync(s.CampaignId);

        await s.Player.Client.PutAsJsonAsync($"{Url(s.CampaignId)}/combatants/{mine.Id}/initiative", new { initiative = 14 });

        Assert.Single(await table.WaitForAsync(e => e.Type == CampaignEventTypes.CharacterUpdated && e.CharacterId == hero.Id, 1));
        Assert.Equal((0, 1), (await UsedAsync(s.Player, hero.Id, surge), await UsedAsync(s.Player, hero.Id, daily)));
    }

    [Fact]
    public async Task The_dm_setting_or_adding_with_an_initiative_recovers_but_changing_it_or_round_resources_do_not()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var hero = await ItemTestHelpers.ActiveFighterAsync(s.Player, s.Dm, s.CampaignId, "Héroe");
        var other = await factory.CreateSignedInUserAsync("Other Player");
        await s.Owner.AddMemberAsync(s.CampaignId, other, CampaignScenario.PlayerRole);
        var ally = await ItemTestHelpers.ActiveFighterAsync(other, s.Dm, s.CampaignId, "Guardia");
        var heroSurge = await SpentResourceAsync(s.Player, hero.Id, "Initiative");
        var allySurge = await SpentResourceAsync(other, ally.Id, "Initiative");
        var heroRound = await SpentResourceAsync(s.Player, hero.Id, "RoundStart");
        var allyTurn = await SpentResourceAsync(other, ally.Id, "TurnStart");
        var fight = await AddAsync(s.Dm, s.CampaignId, new { characterId = hero.Id });

        await PatchAsync(s.Dm, s.CampaignId, Single(fight).Id, new { initiative = 11 });
        await AddAsync(s.Dm, s.CampaignId, new { characterId = ally.Id, initiative = 9 });
        Assert.Equal((0, 0), (await UsedAsync(s.Player, hero.Id, heroSurge), await UsedAsync(other, ally.Id, allySurge)));
        Assert.Equal((1, 1), (await UsedAsync(s.Player, hero.Id, heroRound), await UsedAsync(other, ally.Id, allyTurn)));

        await SpendAsync(s.Player, hero.Id, heroSurge);
        await PatchAsync(s.Dm, s.CampaignId, Single(fight).Id, new { initiative = 12 });
        Assert.Equal(1, await UsedAsync(s.Player, hero.Id, heroSurge));
    }

    private static async Task<Guid> SpentResourceAsync(SignedInUser user, Guid characterId, string recharge)
    {
        var added = await user.Client.PostAsJsonAsync($"{ItemTestHelpers.Dnd5eCharacterUrl(characterId)}/resources", new { name = $"Recurso {recharge}", max = 1, recharge });
        Assert.True(added.IsSuccessStatusCode, await added.Content.ReadAsStringAsync());
        var id = JsonNode.Parse(await added.Content.ReadAsStringAsync())!["id"]!.GetValue<Guid>();
        await SpendAsync(user, characterId, id);
        return id;
    }

    private static async Task SpendAsync(SignedInUser user, Guid characterId, Guid resourceId)
    {
        var spent = await user.Client.PostAsync($"{ItemTestHelpers.Dnd5eCharacterUrl(characterId)}/resources/{resourceId}/spend", null);
        Assert.True(spent.IsSuccessStatusCode, await spent.Content.ReadAsStringAsync());
    }

    private static async Task<int> UsedAsync(SignedInUser user, Guid characterId, Guid resourceId)
    {
        var sheet = JsonNode.Parse(await user.Client.GetStringAsync(ItemTestHelpers.CharacterUrl(characterId)))!;
        return sheet["resources"]!.AsArray().Single(r => r!["id"]!.GetValue<Guid>() == resourceId)!["used"]!.GetValue<int>();
    }
}
