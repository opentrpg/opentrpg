using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task A_rename_reaches_every_member_and_a_settings_change_the_campaign()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync(s.Url, new { name = "Costa de Ámbar" })).StatusCode);
        AssertCampaignAndMembers(s, Take(s.CampaignId, CampaignEventTypes.CampaignUpdated));

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"{s.Url}/settings", new { playersCanTakeFromStash = true })).StatusCode);
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);

        Assert.Equal(HttpStatusCode.Forbidden, (await s.Player.Client.PatchAsJsonAsync(s.Url, new { name = "Nada" })).StatusCode);
        Assert.Empty(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated));
    }

    [Fact]
    public async Task Deleting_the_campaign_tells_every_member_and_nobody_else()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Owner.Client.DeleteAsync(s.Url)).StatusCode);

        var events = Take(s.CampaignId, CampaignEventTypes.CampaignDeleted);
        Assert.Equal(new[] { s.Owner.Id, s.Dm.Id, s.Player.Id }.Order(), events.Select(e => e.UserId!.Value).Order());
    }
}
