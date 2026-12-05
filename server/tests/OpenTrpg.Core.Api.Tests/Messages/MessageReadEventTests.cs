using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Content;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Messages;

namespace OpenTrpg.Core.Api.Tests.Messages;

public sealed class MessageReadEventTests(MapEventsApiFactory factory) : IClassFixture<MapEventsApiFactory>
{
    [Fact]
    public async Task The_first_read_tells_the_sender_the_reader_and_the_dms_and_a_repeated_read_does_not()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var hero = await s.Player.CreateCharacterAsync(s.CampaignId);
        var sent = await s.Dm.Client.PostAsJsonAsync($"/api/v1/campaigns/{s.CampaignId}/messages", new { characterIds = new[] { hero.Id }, body = "Psst." });
        var message = Assert.Single((await sent.Content.ReadFromJsonAsync<List<MessageDto>>())!);

        Assert.Equal(HttpStatusCode.OK, (await s.Player.Client.PostAsync($"/api/v1/messages/{message.Id}/read", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await s.Player.Client.PostAsync($"/api/v1/messages/{message.Id}/read", null)).StatusCode);

        var reads = factory.Notifier.Of(s.CampaignId, CampaignEventTypes.MessageRead);
        Assert.Equal(new[] { s.Owner.Id, s.Dm.Id, s.Player.Id }.Order(), reads.Select(r => r.UserId!.Value).Order());
        Assert.All(reads, read => Assert.Equal((hero.Id, message.Id), (read.Event.CharacterId, read.Event.EntityId)));
    }

    [Fact]
    public async Task A_message_reaches_its_recipient_and_every_dm_but_no_other_player()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var other = await factory.CreateSignedInUserAsync("Otra jugadora");
        await s.Owner.AddMemberAsync(s.CampaignId, other, CampaignScenario.PlayerRole);
        var hero = await s.Player.CreateCharacterAsync(s.CampaignId);

        var sent = await s.Dm.Client.PostAsJsonAsync($"/api/v1/campaigns/{s.CampaignId}/messages", new { characterIds = new[] { hero.Id }, body = "Psst." });
        var message = Assert.Single((await sent.Content.ReadFromJsonAsync<List<MessageDto>>())!);

        var received = factory.Notifier.Of(s.CampaignId, CampaignEventTypes.MessageReceived);
        Assert.Equal(new[] { s.Owner.Id, s.Dm.Id, s.Player.Id }.Order(), received.Select(r => r.UserId!.Value).Order());
        Assert.All(received, e => Assert.Equal(message.Id, e.Event.EntityId));
    }
}
