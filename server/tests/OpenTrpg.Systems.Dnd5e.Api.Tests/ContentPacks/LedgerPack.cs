using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Application.Common;
using OpenTrpg.Core.Application.Items;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

internal static class LedgerPack
{
    public const string Lantern = "Ledger Lantern";

    public const string LanternEs = "Farol del libro";

    public static string LanternIndex(string packId) => $"{packId}-lantern";

    public static async Task ImportAsync(ApiFactory factory, string packId, string version = "1.0.0", bool withLantern = true)
    {
        var lantern = withLantern
            ? $"{{\"index\":\"{LanternIndex(packId)}\",\"name\":\"{Lantern}\",\"category\":\"Other\",\"costCp\":200,\"weightLb\":2,\"description\":[\"A lantern.\"],\"localized\":{{\"es\":{{\"name\":\"{LanternEs}\"}}}}}},"
            : string.Empty;
        var pack = $$"""
            {"formatVersion":1,"system":"dnd5e","id":"{{packId}}","name":"Example Ledger","version":"{{version}}",
             "items":[{{lantern}}{"index":"{{packId}}-quill","name":"Ledger Quill","category":"Other","costCp":10,"description":["A quill."]}]}
            """;
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, await import.Content.ReadAsStringAsync());
    }

    public static async Task<Guid> ItemIdAsync(CampaignScenario s, string name)
    {
        var page = await s.Player.Client.GetFromJsonAsync<PagedResult<ItemSummaryDto>>(
            $"/api/v1/systems/dnd5e/catalog/items?search={Uri.EscapeDataString(name)}&pageSize=50&campaignId={s.CampaignId}");
        return page!.Items.First(i => i.Name == name).Id;
    }

    public static async Task<JsonElement> GetAsync(SignedInUser actor, string url, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await actor.Client.SendAsync(request);
        Assert.True(response.StatusCode == HttpStatusCode.OK, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    public static (string? Name, string? OriginalName, string? Index) Named(JsonElement element, string name, string originalName, string index) =>
        (element.GetProperty(name).GetString(), element.GetProperty(originalName).GetString(), element.GetProperty(index).GetString());
}
