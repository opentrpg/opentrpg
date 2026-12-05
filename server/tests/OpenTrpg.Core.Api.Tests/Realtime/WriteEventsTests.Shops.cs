using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task Every_change_of_an_open_shop_reaches_the_campaign_and_of_a_closed_one_only_the_dms()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);
        var shop = await s.Dm.CreateShopAsync(s.CampaignId, "Armería", open: false);
        var url = ItemTestHelpers.ShopUrl(shop.Id);
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        var custom = await s.Dm.AddShopItemAsync(shop.Id, new { overrides = new { name = "Cuerda" }, price = 10 });
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync(url, new { isOpen = true })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        var dagger = await s.Dm.CreateHomebrewAsync(s.CampaignId, new { name = "Daga rúnica", category = "Weapon" });
        factory.Notifier.Clear(s.CampaignId);
        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PostAsJsonAsync($"{url}/items/bulk", new { items = new[] { new { templateId = dagger.Id } } })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"{url}/items/{custom.Id}", new { price = 12 })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"{url}/items/{custom.Id}")).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync(url, new { isOpen = false })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync(url)).StatusCode);
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.ShopUpdated), shop.Id);

        var open = await s.Dm.CreateShopAsync(s.CampaignId, "Mercado");
        factory.Notifier.Clear(s.CampaignId);
        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync(ItemTestHelpers.ShopUrl(open.Id))).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.ShopUpdated), open.Id);
    }
}
