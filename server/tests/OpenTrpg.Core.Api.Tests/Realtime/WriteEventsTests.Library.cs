using System.Net;
using System.Net.Http.Json;
using OpenTrpg.Core.Api.Tests.Content;
using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Library;

namespace OpenTrpg.Core.Api.Tests.Realtime;

public sealed partial class WriteEventsTests
{
    [Fact]
    public async Task Library_documents_reach_every_campaign_and_recommendations_their_campaign()
    {
        var s = await factory.CreateCampaignScenarioAsync();
        var other = await factory.CreateCampaignScenarioAsync();
        var admin = await factory.CreateAdminClientAsync();
        var pdf = await admin.UploadOkAsync(ContentTestHelpers.Pdf(), "LibraryDocument");
        factory.Notifier.Clear(s.CampaignId);
        factory.Notifier.Clear(other.CampaignId);

        var created = await admin.PostAsJsonAsync("/api/v1/library", new { title = "Bestiario", category = "Supplement", fileId = pdf.Id });
        var document = (await created.Content.ReadFromJsonAsync<LibraryDocumentDto>())!;
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);
        AssertCampaignWide(Take(other.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.PutAsJsonAsync($"{s.Url}/library/{document.Id}", new { note = "Capítulo 1" })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);
        Assert.Empty(Take(other.CampaignId, CampaignEventTypes.LibraryUpdated));

        Assert.Equal(HttpStatusCode.NoContent, (await s.Dm.Client.DeleteAsync($"{s.Url}/library/{document.Id}")).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);

        Assert.Equal(HttpStatusCode.OK, (await admin.PatchAsJsonAsync($"/api/v1/library/{document.Id}", new { title = "Bestiario II" })).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);
        AssertCampaignWide(Take(other.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);

        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"/api/v1/library/{document.Id}")).StatusCode);
        AssertCampaignWide(Take(s.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);
        AssertCampaignWide(Take(other.CampaignId, CampaignEventTypes.LibraryUpdated), document.Id);
    }
}
