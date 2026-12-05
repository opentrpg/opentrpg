using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Content;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests(MapEventsApiFactory factory) : IClassFixture<MapEventsApiFactory>
{
    [Fact]
    public async Task A_role_change_and_an_ownership_transfer_reach_the_whole_campaign()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);

        var demoted = await s.Owner.Client.PatchAsJsonAsync($"{s.Url}/members/{s.Dm.Id}", new { role = "Player" });
        Assert.Equal(HttpStatusCode.OK, demoted.StatusCode);
        Assert.Null(Assert.Single(factory.Notifier.Of(s.CampaignId, CampaignEventTypes.MembersUpdated)).UserId);

        factory.Notifier.Clear(s.CampaignId);
        var transfer = await s.Owner.Client.PostAsJsonAsync($"{s.Url}/transfer-ownership", new { toUserId = s.Player.Id, previousOwnerRole = "Player" });
        Assert.Equal(HttpStatusCode.OK, transfer.StatusCode);
        Assert.Null(Assert.Single(factory.Notifier.Of(s.CampaignId, CampaignEventTypes.MembersUpdated)).UserId);
    }
}
