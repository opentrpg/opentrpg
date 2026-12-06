using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Realtime;
using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Campaigns;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed class UserScopeEventsTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task A_rename_reaches_every_member_without_joining_the_campaign()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        await using var player = await HubEventRecorder.ConnectAsync(factory, s.Player);
        await using var outsider = await HubEventRecorder.ConnectAsync(factory, s.Outsider);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync(s.Url, new { name = "Costa de Ámbar" })).StatusCode);

        var e = await WaitForAsync(player, s.CampaignId, CampaignEventTypes.CampaignUpdated);
        Assert.Null(e.Prev);
        await Task.Delay(300);
        Assert.Empty(outsider.Events);
    }

    [Fact]
    public async Task Role_changes_and_ownership_transfers_reach_every_member_without_joining()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        await using var player = await HubEventRecorder.ConnectAsync(factory, s.Player);
        await using var dm = await HubEventRecorder.ConnectAsync(factory, s.Dm);

        Assert.Equal(HttpStatusCode.OK, (await s.Owner.Client.PatchAsJsonAsync($"{s.Url}/members/{s.Dm.Id}", new { role = "Player" })).StatusCode);
        await WaitForAsync(dm, s.CampaignId, CampaignEventTypes.MembersUpdated);
        await WaitForAsync(player, s.CampaignId, CampaignEventTypes.MembersUpdated);

        var transfer = await s.Owner.Client.PostAsJsonAsync($"{s.Url}/transfer-ownership", new { toUserId = s.Player.Id, previousOwnerRole = "Player" });
        Assert.Equal(HttpStatusCode.OK, transfer.StatusCode);
        await WaitForAsync(dm, s.CampaignId, CampaignEventTypes.MembersUpdated, 2);
    }

    [Fact]
    public async Task Invitations_and_membership_changes_reach_the_affected_users_without_joining()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        await using var outsider = await HubEventRecorder.ConnectAsync(factory, s.Outsider);
        await using var player = await HubEventRecorder.ConnectAsync(factory, s.Player);

        var first = await InviteOutsiderAsync(s);
        await WaitForAsync(outsider, s.CampaignId, CampaignEventTypes.InvitationReceived);
        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"{s.Url}/invitations/{first.Id}")).StatusCode);
        await WaitForAsync(outsider, s.CampaignId, CampaignEventTypes.MembersUpdated);

        var second = await InviteOutsiderAsync(s);
        Assert.Equal(HttpStatusCode.OK, (await s.Outsider.Client.PostAsync($"/api/v1/invitations/{second.Id}/accept", null)).StatusCode);
        await WaitForAsync(player, s.CampaignId, CampaignEventTypes.MembersUpdated);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Owner.Client.DeleteAsync($"{s.Url}/members/{s.Outsider.Id}")).StatusCode);
        await WaitForAsync(outsider, s.CampaignId, CampaignEventTypes.MembershipRemoved);
        await WaitForAsync(player, s.CampaignId, CampaignEventTypes.MembersUpdated, 2);
    }

    [Fact]
    public async Task A_new_campaign_reaches_the_creators_other_connections()
    {
        var user = await factory.CreateSignedInUserAsync();
        await using var other = await HubEventRecorder.ConnectAsync(factory, user);

        var response = await user.Client.PostAsJsonAsync("/api/v1/campaigns", new { name = "Nueva", description = "" });
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var created = await response.Content.ReadFromJsonAsync<CampaignDto>();

        await WaitForAsync(other, created!.Id, CampaignEventTypes.MembersUpdated);
    }

    private static async Task<CampaignInvitationDto> InviteOutsiderAsync(CampaignScenario s)
    {
        var response = await s.Dm.Client.PostAsJsonAsync($"{s.Url}/members", new { userId = s.Outsider.Id, role = "Player" });
        Assert.Equal(HttpStatusCode.Accepted, response.StatusCode);
        return (await response.Content.ReadFromJsonAsync<CampaignInvitationDto>())!;
    }

    private static async Task<HubEvent> WaitForAsync(HubEventRecorder recorder, Guid campaignId, string type, int count = 1) =>
        (await recorder.WaitForAsync(e => e.CampaignId == campaignId && e.Type == type, count))[^1];
}
