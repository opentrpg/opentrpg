using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Common;
using OpenTrpg.Core.Application.Items;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public partial class LocalizedItemNamesTests(CatalogApiFactory factory) : IClassFixture<CatalogApiFactory>
{
    private const string Blade = "Gleam Blade";

    private const string Charm = "Gleam Charm";

    private const string Pack = """
        {"formatVersion":1,"system":"dnd5e","id":"example-gleam","name":"Example Gleam","version":"1.0.0",
         "items":[
           {"index":"example-gleam-blade","name":"Gleam Blade","costCp":1500,"weightLb":3,"description":["A bright blade."],
            "localized":{"es":{"name":"Hoja centelleante","description":["Una hoja brillante."]}},
            "weapon":{"category":"martial","range":"melee","damage":"1d8","damageType":"slashing","properties":[]},
            "modifiers":[{"kind":"AttackBonus","value":1}]},
           {"index":"example-gleam-charm","name":"Gleam Charm","category":"MagicItem","rarity":"Uncommon","costCp":1000,"description":["A charm."],
            "localized":{"es":{"name":"Amuleto centelleante"}},
            "modifiers":[{"kind":"ArmorClassBonus","value":1}]}]}
        """;

    [Fact]
    public async Task Inventory_items_carry_the_pack_name_in_the_request_language()
    {
        var (s, hero) = await HeroAsync();
        await s.Dm.AddItemAsync(hero, new { templateId = await ItemIdAsync(s, Blade), quantity = 1 });

        var es = BladeEntry((await GetAsync(s.Player, ItemTestHelpers.InventoryUrl(hero), "es")).GetProperty("items"));
        Assert.Equal("Hoja centelleante", es.GetProperty("effective").GetProperty("name").GetString());
        Assert.Equal("Hoja centelleante", es.GetProperty("templateName").GetString());
        Assert.Equal("Una hoja brillante.", es.GetProperty("effective").GetProperty("description")[0].GetString());
        var en = BladeEntry((await GetAsync(s.Player, ItemTestHelpers.InventoryUrl(hero), "en")).GetProperty("items"));
        Assert.Equal(Blade, en.GetProperty("effective").GetProperty("name").GetString());
        var sheet = await GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero), "es");
        Assert.Equal("Hoja centelleante", BladeEntry(sheet.GetProperty("inventory").GetProperty("items")).GetProperty("effective").GetProperty("name").GetString());
    }

    private static JsonElement BladeEntry(JsonElement items) =>
        items.EnumerateArray().Single(i => i.GetProperty("templateIndex").GetString() == "example-gleam-blade");

    private async Task<(CampaignScenario S, Guid Hero)> HeroAsync()
    {
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(Pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, await import.Content.ReadAsStringAsync());
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync("example-gleam");
        var hero = await ContentPackCreationTests.DraftAsync(s, "fighter", 1, new { str = 14, dex = 12, con = 14, @int = 10, wis = 10, cha = 8 });
        return (s, hero.Id);
    }

    private static async Task<Guid> ItemIdAsync(CampaignScenario s, string name)
    {
        var page = await s.Player.Client.GetFromJsonAsync<PagedResult<ItemSummaryDto>>(
            $"/api/v1/systems/dnd5e/catalog/items?search={Uri.EscapeDataString(name)}&pageSize=50&campaignId={s.CampaignId}");
        return page!.Items.First(i => i.Name == name).Id;
    }

    private static async Task<JsonElement> GetAsync(SignedInUser actor, string url, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await actor.Client.SendAsync(request);
        Assert.True(response.StatusCode == HttpStatusCode.OK, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }
}
