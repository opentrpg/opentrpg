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

    private IReadOnlyList<RecordedEvent> Take(Guid campaignId, string type)
    {
        var events = factory.Notifier.Of(campaignId, type);
        factory.Notifier.Clear(campaignId);
        return events;
    }

    private static void AssertCampaignWide(IReadOnlyList<RecordedEvent> events, Guid entityId)
    {
        var e = Assert.Single(events);
        Assert.Equal((null, (Guid?)entityId), (e.UserId, e.Event.EntityId));
    }

    private static void AssertDmsOnly(CampaignScenario s, IReadOnlyList<RecordedEvent> events, Guid entityId)
    {
        Assert.Equal(new[] { s.Owner.Id, s.Dm.Id }.Order(), events.Select(e => e.UserId!.Value).Order());
        Assert.All(events, e => Assert.Equal(entityId, e.Event.EntityId));
    }
}
