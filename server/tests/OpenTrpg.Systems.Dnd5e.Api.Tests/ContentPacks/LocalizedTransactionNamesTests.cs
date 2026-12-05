using System.Net.Http.Json;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using static OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks.LedgerPack;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public sealed class LocalizedTransactionNamesTests(CatalogApiFactory factory) : IClassFixture<CatalogApiFactory>
{
    [Fact]
    public async Task Trades_and_stash_movements_name_pack_items_in_the_request_language()
    {
        const string pack = "example-ledger-trades";
        await ImportAsync(factory, pack);
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync(pack);
        var hero = await s.Player.CreateCharacterAsync(s.CampaignId, "Comprador");
        await s.Dm.GiveMoneyAsync(hero.Id, 1000);
        var lantern = await ItemIdAsync(s, Lantern);
        var shop = await s.Dm.CreateShopAsync(s.CampaignId);
        var shopLantern = await s.Dm.AddShopItemAsync(shop.Id, new { templateId = lantern, price = 200 });
        var shopTorch = await s.Dm.AddShopItemAsync(shop.Id, new { templateId = await s.Player.SrdItemIdAsync("Torch"), price = 1 });
        var bought = await (await s.Player.BuyAsync(shop.Id, hero.Id, shopLantern.Id)).ReadTradeAsync();
        await (await s.Player.BuyAsync(shop.Id, hero.Id, shopTorch.Id)).ReadTradeAsync();
        await (await s.Player.SellAsync(shop.Id, hero.Id, bought.Inventory.Items.Single(i => i.TemplateId == lantern).Id)).ReadTradeAsync();
        var stashed = await s.Dm.Client.PostAsJsonAsync(StashUrl(s), new { templateId = lantern, quantity = 2 });
        Assert.True(stashed.IsSuccessStatusCode, await stashed.Content.ReadAsStringAsync());
        var renamed = await s.Dm.Client.PostAsJsonAsync(StashUrl(s), new { templateId = lantern, quantity = 1, overrides = new { name = "Ledger Relic" } });
        Assert.True(renamed.IsSuccessStatusCode, await renamed.Content.ReadAsStringAsync());

        var es = await TransactionsAsync(s, "es");
        var index = LanternIndex(pack);
        Assert.Equal((LanternEs, Lantern, index), Named(Single(es, "Purchase", LanternEs)));
        Assert.Equal((LanternEs, Lantern, index), Named(Single(es, "Sale", LanternEs)));
        Assert.Equal((LanternEs, Lantern, index), Named(Single(es, "StashAdd", LanternEs)));
        Assert.Equal(("Ledger Relic", null, null), Named(Single(es, "StashAdd", "Ledger Relic")));
        Assert.Equal(("Torch", null, "torch"), Named(Single(es, "Purchase", "Torch")));
        var en = await TransactionsAsync(s, "en");
        Assert.Equal((Lantern, null, index), Named(Single(en, "Sale", Lantern)));
    }

    [Fact]
    public async Task A_transaction_keeps_its_stored_name_once_the_pack_drops_the_item()
    {
        const string pack = "example-ledger-gone";
        await ImportAsync(factory, pack);
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync(pack);
        var stashed = await s.Dm.Client.PostAsJsonAsync(StashUrl(s), new { templateId = await ItemIdAsync(s, Lantern), quantity = 1 });
        Assert.True(stashed.IsSuccessStatusCode, await stashed.Content.ReadAsStringAsync());
        var stash = await GetAsync(s.Dm, $"/api/v1/campaigns/{s.CampaignId}/stash", "en");
        var removed = await s.Dm.Client.DeleteAsync($"{StashUrl(s)}/{stash.GetProperty("items")[0].GetProperty("id").GetGuid()}");
        Assert.True(removed.IsSuccessStatusCode, await removed.Content.ReadAsStringAsync());
        Assert.Equal(LanternEs, (await TransactionsAsync(s, "es"))[0].GetProperty("itemName").GetString());

        await ImportAsync(factory, pack, "2.0.0", withLantern: false);

        var es = await TransactionsAsync(s, "es");
        Assert.Equal([(Lantern, null, null), (Lantern, null, null)], es.Select(Named));
    }

    private static string StashUrl(CampaignScenario s) => $"/api/v1/campaigns/{s.CampaignId}/stash/items";

    private static async Task<List<JsonElement>> TransactionsAsync(CampaignScenario s, string language) =>
        (await GetAsync(s.Dm, $"/api/v1/campaigns/{s.CampaignId}/transactions", language)).GetProperty("items").EnumerateArray().ToList();

    private static JsonElement Single(List<JsonElement> transactions, string type, string name) =>
        transactions.Single(t => t.GetProperty("type").GetString() == type && t.GetProperty("itemName").GetString() == name);

    private static (string?, string?, string?) Named(JsonElement transaction) =>
        LedgerPack.Named(transaction, "itemName", "itemOriginalName", "itemIndex");
}
