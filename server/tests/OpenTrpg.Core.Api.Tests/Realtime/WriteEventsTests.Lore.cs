using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Content;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task Lore_that_players_see_or_saw_reaches_the_campaign_and_hidden_lore_only_the_dms()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        factory.Notifier.Clear(s.CampaignId);
        var lore = await s.Dm.CreateLoreAsync(s.CampaignId, "Puerto Gris");
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LoreUpdated), lore.Id);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"/api/v1/lore/{lore.Id}", new { visibility = "DmOnly" })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LoreUpdated), lore.Id);

        Assert.Equal(HttpStatusCode.OK, (await s.Dm.Client.PatchAsJsonAsync($"/api/v1/lore/{lore.Id}", new { title = "Puerto Negro" })).StatusCode);
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.LoreUpdated), lore.Id);

        var file = await s.Dm.UploadOkAsync(ContentTestHelpers.Pdf(), "LoreAttachment", s.CampaignId, fileName: "notas.pdf");
        var attached = await s.Dm.Client.PostAsJsonAsync($"/api/v1/lore/{lore.Id}/attachments", new { fileId = file.Id });
        Assert.Equal(HttpStatusCode.Created, attached.StatusCode);
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.LoreUpdated), lore.Id);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"/api/v1/lore/{lore.Id}")).StatusCode);
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.LoreUpdated), lore.Id);

        var shown = await s.Dm.CreateLoreAsync(s.CampaignId, "Faro");
        factory.Notifier.Clear(s.CampaignId);
        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"/api/v1/lore/{shown.Id}")).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LoreUpdated), shown.Id);

        var hidden = await s.Dm.CreateLoreAsync(s.CampaignId, "Cripta", "DmOnly");
        AssertDmsOnly(s, Take(s.CampaignId, CampaignEventTypes.LoreUpdated), hidden.Id);
    }
}
