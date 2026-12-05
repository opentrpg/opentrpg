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
         "classes":[{"index":"example-gleam-seer","name":"Gleam Seer","hitDie":8,"auxiliary":true,"localized":{"es":{"name":"Vidente centelleante"}},
           "levels":[{"level":1,"features":[{"index":"example-gleam-sight","name":"Sight","description":["You see."]}]}]}],
         "items":[
           {"index":"example-gleam-blade","name":"Gleam Blade","costCp":1500,"weightLb":3,"description":["A bright blade."],
            "localized":{"es":{"name":"Hoja centelleante","description":["Una hoja brillante."]}},
            "weapon":{"category":"martial","range":"melee","damage":"1d8","damageType":"slashing","properties":[]},
            "modifiers":[{"kind":"AttackBonus","value":1}]},
           {"index":"example-gleam-charm","name":"Gleam Charm","category":"MagicItem","rarity":"Uncommon","costCp":1000,"description":["A charm."],
            "localized":{"es":{"name":"Amuleto centelleante"}},
            "modifiers":[{"kind":"ArmorClassBonus","value":1}]},
           {"index":"example-gleam-arm","name":"Gleam Arm","category":"MagicItem","rarity":"Uncommon","description":["An arm."],
            "localized":{"es":{"name":"Brazo centelleante"}},"effects":["Glows."],"graft":{"slot":"arms"}},
           {"index":"example-gleam-claw","name":"Gleam Claw","category":"MagicItem","rarity":"Uncommon","description":["A claw."],
            "effects":["Cuts."],"graft":{"slot":"arms"}},
           {"index":"example-gleam-ring","name":"Gleam Ring","category":"MagicItem","rarity":"Rare","requiresAttunement":true,
            "attunementClasses":["example-gleam-seer"],"description":["A ring."]}]}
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

    [Fact]
    public async Task Attacks_and_bonus_labels_name_pack_items_in_the_request_language()
    {
        var (s, hero) = await HeroAsync();
        await EquipAsync(s, hero, Blade);
        await EquipAsync(s, hero, Charm);

        var es = await GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero), "es");
        var attack = BladeAttack(es);
        Assert.Equal(("Hoja centelleante", Blade), (attack.GetProperty("name").GetString(), attack.GetProperty("originalName").GetString()));
        Assert.Contains(attack.GetProperty("attackBreakdown").GetProperty("parts").EnumerateArray(), p => p.GetProperty("label").GetString() == "Hoja centelleante");
        var sheet = es.GetProperty("sheet").GetRawText();
        Assert.Contains("\"Amuleto centelleante\"", sheet, StringComparison.Ordinal);
        Assert.DoesNotContain(Charm, sheet, StringComparison.Ordinal);
        var en = await GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero), "en");
        Assert.Equal(Blade, BladeAttack(en).GetProperty("name").GetString());
        Assert.Equal(attack.GetProperty("attackBonus").GetInt32(), BladeAttack(en).GetProperty("attackBonus").GetInt32());
        Assert.Contains($"\"{Charm}\"", en.GetProperty("sheet").GetRawText(), StringComparison.Ordinal);
    }

    [Fact]
    public async Task Shop_and_stash_items_carry_the_pack_name_in_the_request_language()
    {
        var (s, _) = await HeroAsync();
        var templateId = await ItemIdAsync(s, Blade);
        var shop = await s.Dm.CreateShopAsync(s.CampaignId);
        await s.Dm.AddShopItemAsync(shop.Id, new { templateId, price = 1500 });
        var stashed = await s.Dm.Client.PostAsJsonAsync($"/api/v1/campaigns/{s.CampaignId}/stash/items", new { templateId, quantity = 1 });
        Assert.True(stashed.IsSuccessStatusCode, await stashed.Content.ReadAsStringAsync());

        string? ShopName(JsonElement dto) => dto.GetProperty("items")[0].GetProperty("effective").GetProperty("name").GetString();
        string? StashName(JsonElement dto) => dto.GetProperty("items")[0].GetProperty("item").GetProperty("name").GetString();
        Assert.Equal("Hoja centelleante", ShopName(await GetAsync(s.Player, ItemTestHelpers.ShopUrl(shop.Id), "es")));
        Assert.Equal(Blade, ShopName(await GetAsync(s.Player, ItemTestHelpers.ShopUrl(shop.Id), "en")));
        Assert.Equal("Hoja centelleante", StashName(await GetAsync(s.Player, $"/api/v1/campaigns/{s.CampaignId}/stash", "es")));
        Assert.Equal(Blade, StashName(await GetAsync(s.Player, $"/api/v1/campaigns/{s.CampaignId}/stash", "en")));
    }

    [Fact]
    public async Task The_attunement_class_error_names_pack_classes_in_the_request_language()
    {
        var (s, hero) = await HeroAsync();
        var ring = await s.Dm.AddItemAsync(hero, new { templateId = await ItemIdAsync(s, "Gleam Ring"), quantity = 1 });

        Assert.Contains("Vidente centelleante", await AttuneErrorAsync(s, hero, ring.Id, "es"), StringComparison.Ordinal);
        Assert.Contains("Gleam Seer", await AttuneErrorAsync(s, hero, ring.Id, "en"), StringComparison.Ordinal);
    }

    private static async Task<string> AttuneErrorAsync(CampaignScenario s, Guid hero, Guid itemId, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Patch, $"{ItemTestHelpers.InventoryUrl(hero)}/{itemId}")
        {
            Content = JsonContent.Create(new { system = new { attuned = true } }),
        };
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await s.Player.Client.SendAsync(request);
        var text = await response.Content.ReadAsStringAsync();
        Assert.False(response.IsSuccessStatusCode, text);
        return text;
    }

    [Fact]
    public async Task A_taken_graft_slot_names_the_equipped_graft_in_the_request_language()
    {
        var (s, hero) = await HeroAsync();
        await EquipAsync(s, hero, "Gleam Arm");
        var claw = await s.Dm.AddItemAsync(hero, new { templateId = await ItemIdAsync(s, "Gleam Claw"), quantity = 1 });

        using var request = new HttpRequestMessage(HttpMethod.Patch, $"{ItemTestHelpers.InventoryUrl(hero)}/{claw.Id}") { Content = JsonContent.Create(new { equipped = true }) };
        request.Headers.TryAddWithoutValidation("Accept-Language", "es");
        var refused = await s.Player.Client.SendAsync(request);
        var text = await refused.Content.ReadAsStringAsync();
        Assert.False(refused.IsSuccessStatusCode, text);
        Assert.Contains("Brazo centelleante", text, StringComparison.Ordinal);
        var grafts = (await GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero), "es")).GetProperty("grafts").EnumerateArray().Select(g => g.GetProperty("name").GetString());
        Assert.Contains("Brazo centelleante", grafts);
    }

    private static JsonElement BladeAttack(JsonElement detail) =>
        detail.GetProperty("combat").GetProperty("attacks").EnumerateArray().Single(a => a.GetProperty("name").GetString() is "Hoja centelleante" or Blade);

    private static async Task EquipAsync(CampaignScenario s, Guid hero, string name)
    {
        var item = await s.Dm.AddItemAsync(hero, new { templateId = await ItemIdAsync(s, name), quantity = 1 });
        var equipped = await s.Player.PatchItemAsync(hero, item.Id, new { equipped = true });
        Assert.True(equipped.StatusCode == HttpStatusCode.OK, await equipped.Content.ReadAsStringAsync());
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
