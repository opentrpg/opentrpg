using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task Homebrew_items_refresh_the_campaign_catalog_of_every_member()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);
        var url = ItemTestHelpers.ItemsUrl(s.CampaignId);

        var item = await s.Dm.CreateHomebrewAsync(s.CampaignId, new { name = "Daga rúnica", category = "Weapon" });
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"{url}/{item.Id}", new { name = "Daga del Alba" })).StatusCode);
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"{url}/{item.Id}")).StatusCode);
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);
    }
}
