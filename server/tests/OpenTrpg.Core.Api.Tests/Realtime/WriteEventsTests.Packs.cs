using System.Net;
using System.Net.Http.Headers;
using System.Text;
using OpenTrpg.Core.Application.Abstractions;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task A_pack_imported_or_deleted_refreshes_every_campaign_of_its_system()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var admin = await factory.CreateAdminClientAsync();
        var id = $"example-events-{Guid.NewGuid():N}"[..30];
        factory.Notifier.Clear(s.CampaignId);

        using var form = new MultipartFormDataContent();
        var file = new StringContent($$"""{ "formatVersion": 1, "id": "{{id}}", "name": "Ejemplo", "version": "1.0.0" }""", Encoding.UTF8);
        file.Headers.ContentType = new MediaTypeHeaderValue("application/json");
        form.Add(file, "file", "pack.json");
        var imported = await admin.PostAsync("/api/v1/admin/content-packs", form);
        Assert.True(imported.StatusCode == HttpStatusCode.Created, await imported.Content.ReadAsStringAsync());
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);

        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"/api/v1/admin/content-packs/{id}")).StatusCode);
        Assert.Null(Assert.Single(Take(s.CampaignId, CampaignEventTypes.CampaignUpdated)).UserId);
    }
}
