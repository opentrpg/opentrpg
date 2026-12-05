using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.ChangeRequests;
using static OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks.LedgerPack;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public sealed class LocalizedChangeRequestItemsTests(CatalogApiFactory factory) : IClassFixture<CatalogApiFactory>
{
    [Fact]
    public async Task Item_requests_name_the_pack_item_in_the_request_language()
    {
        const string pack = "example-ledger-requests";
        var (s, hero, lantern) = await HeroAsync(pack);
        var owned = await s.Dm.AddItemAsync(hero, new { templateId = lantern, quantity = 1 });
        var removal = await RequestAsync(await s.Player.Client.DeleteAsync($"{ItemTestHelpers.InventoryUrl(hero)}/{owned.Id}"));
        var addition = await RequestAsync(await s.Player.Client.PostAsJsonAsync(ItemTestHelpers.InventoryUrl(hero), new { templateId = lantern, quantity = 1 }));
        var custom = await RequestAsync(await s.Player.Client.PostAsJsonAsync(ItemTestHelpers.InventoryUrl(hero), new { templateId = lantern, quantity = 1, overrides = new { name = "Ledger Relic" } }));

        var index = LanternIndex(pack);
        Assert.Equal((LanternEs, Lantern, index), Named(await GetAsync(s.Player, $"/api/v1/change-requests/{removal}", "es")));
        Assert.Equal((Lantern, null, index), Named(await GetAsync(s.Player, $"/api/v1/change-requests/{removal}", "en")));
        var listed = (await GetAsync(s.Dm, $"/api/v1/campaigns/{s.CampaignId}/change-requests", "es")).EnumerateArray().ToDictionary(r => r.GetProperty("id").GetGuid());
        Assert.Equal((LanternEs, Lantern, index), Named(listed[removal]));
        Assert.Equal((LanternEs, Lantern, index), Named(listed[addition]));
        Assert.Equal(("Ledger Relic", null, null), Named(listed[custom]));
        Assert.Equal(Lantern, listed[removal].GetProperty("payload").GetProperty("itemName").GetString());
    }

    [Fact]
    public async Task A_removal_keeps_its_stored_name_once_the_pack_drops_the_item()
    {
        const string pack = "example-ledger-removed";
        var (s, hero, lantern) = await HeroAsync(pack);
        var owned = await s.Dm.AddItemAsync(hero, new { templateId = lantern, quantity = 1 });
        var removal = await RequestAsync(await s.Player.Client.DeleteAsync($"{ItemTestHelpers.InventoryUrl(hero)}/{owned.Id}"));
        await s.Dm.ApproveAsync(removal);

        await ImportAsync(factory, pack, "2.0.0", withLantern: false);

        Assert.Equal((Lantern, null, null), Named(await GetAsync(s.Player, $"/api/v1/change-requests/{removal}", "es")));
    }

    private async Task<(CampaignScenario S, Guid Hero, Guid Lantern)> HeroAsync(string pack)
    {
        await ImportAsync(factory, pack);
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync(pack);
        var hero = await s.Player.CreateActiveCharacterAsync(s.Dm, s.CampaignId);
        return (s, hero.Id, await ItemIdAsync(s, Lantern));
    }

    private static async Task<Guid> RequestAsync(HttpResponseMessage response)
    {
        Assert.True(response.StatusCode == HttpStatusCode.Accepted, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<ChangeRequestDto>())!.Id;
    }

    private static (string?, string?, string?) Named(JsonElement request) =>
        LedgerPack.Named(request.GetProperty("item"), "name", "originalName", "index");
}
