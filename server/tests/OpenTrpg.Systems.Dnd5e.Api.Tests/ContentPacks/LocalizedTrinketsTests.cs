using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public sealed class LocalizedTrinketsApiFactory : ApiFactory
{
    protected override bool SeedCatalog => true;
}

public class LocalizedTrinketsTests(LocalizedTrinketsApiFactory factory) : IClassFixture<LocalizedTrinketsApiFactory>
{
    private const string Pack = """
        {"formatVersion":1,"system":"dnd5e","id":"example-oddments","name":"Example Oddments","version":"1.0.0",
         "items":[{"index":"example-oddments-marble","name":"Glass Marble","category":"Other","subcategory":"Trinket","description":["A marble."],
                   "localized":{"es":{"name":"Canica de cristal","description":["Una canica."]}}}],
         "trinkets":[{"roll":50,"item":"example-oddments-marble"}]}
        """;

    [Fact]
    public async Task Trinkets_carry_the_item_name_and_description_in_the_request_language()
    {
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(Pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, await import.Content.ReadAsStringAsync());
        var s = await factory.CreateCampaignScenarioAsync();

        Assert.Equal(("Canica de cristal", "Una canica."), await MarbleAsync(s.Player, "es"));
        Assert.Equal(("Glass Marble", "A marble."), await MarbleAsync(s.Player, "en"));
    }

    private static async Task<(string?, string?)> MarbleAsync(SignedInUser actor, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Get, "/api/v1/systems/dnd5e/catalog/trinkets");
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await actor.Client.SendAsync(request);
        Assert.True(response.StatusCode == HttpStatusCode.OK, await response.Content.ReadAsStringAsync());
        var marble = (await response.Content.ReadFromJsonAsync<JsonElement>()).EnumerateArray().Single(t => t.GetProperty("roll").GetInt32() == 50);
        return (marble.GetProperty("name").GetString(), marble.GetProperty("description").GetString());
    }
}
