using System.Net;
using System.Text;
using System.Text.Json;
using OpenTrpg.Core.Api.Tests;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public sealed class LocalizedEquipmentCategoriesApiFactory : ApiFactory
{
    protected override bool SeedCatalog => true;
}

public class LocalizedEquipmentCategoriesTests(LocalizedEquipmentCategoriesApiFactory factory) : IClassFixture<LocalizedEquipmentCategoriesApiFactory>
{
    private const string Pack = """
        {"formatVersion":1,"system":"dnd5e","id":"example-kits","name":"Example Kits","version":"1.0.0",
         "items":[{"index":"example-kits-flute","name":"Reed Flute","category":"Tool","description":["A flute."],
                   "localized":{"es":{"name":"Flauta de caña"}}}],
         "reference":{"equipmentCategories":[{"index":"example-kits-pipes","name":"Example Pipes","items":["example-kits-flute","dagger"],
                   "localized":{"es":{"name":"Flautas de ejemplo"}}}]},
         "backgrounds":[{"index":"example-kits-piper","name":"Example Piper",
                   "startingEquipment":{"choices":[{"options":[
                     {"label":"Any example pipe","category":"example-kits-pipes"},
                     {"label":"Any martial weapon","category":"martial-weapons"}]}]}}]}
        """;

    [Fact]
    public async Task The_category_picker_names_pack_items_and_categories_in_the_request_language()
    {
        var actor = await ImportAsync();

        var es = await GetAsync(actor, "/api/v1/systems/dnd5e/catalog/equipment-categories/example-kits-pipes", "es");
        Assert.Equal(("Flautas de ejemplo", "Example Pipes"), Named(es));
        var items = es.GetProperty("items").EnumerateArray().ToDictionary(i => i.GetProperty("index").GetString()!);
        Assert.Equal(("Flauta de caña", "Reed Flute"), Named(items["example-kits-flute"]));
        Assert.Equal(("Dagger", null), Named(items["dagger"]));

        var en = await GetAsync(actor, "/api/v1/systems/dnd5e/catalog/equipment-categories/example-kits-pipes", "en");
        Assert.Equal(("Example Pipes", null), Named(en));
        Assert.Equal(("Reed Flute", null), Named(en.GetProperty("items").EnumerateArray().Single(i => i.GetProperty("index").GetString() == "example-kits-flute")));
    }

    [Fact]
    public async Task Starting_category_picks_name_pack_categories_in_the_request_language()
    {
        var actor = await ImportAsync();

        Assert.Equal([("Flautas de ejemplo", "Example Pipes"), ("Martial Weapons", null)], await PicksAsync(actor, "es"));
        Assert.Equal([("Example Pipes", null), ("Martial Weapons", null)], await PicksAsync(actor, "en"));
    }

    private async Task<SignedInUser> ImportAsync()
    {
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(Pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK or HttpStatusCode.Conflict, await import.Content.ReadAsStringAsync());
        return await factory.CreateSignedInUserAsync();
    }

    private static async Task<List<(string?, string?)>> PicksAsync(SignedInUser actor, string language)
    {
        var backgrounds = await GetAsync(actor, "/api/v1/systems/dnd5e/catalog/backgrounds", language);
        var piper = backgrounds.EnumerateArray().Single(b => b.GetProperty("index").GetString() == "example-kits-piper");
        return piper.GetProperty("startingEquipment").GetProperty("choices")[0].GetProperty("options").EnumerateArray()
            .Select(o => Named(o.GetProperty("categories")[0]))
            .ToList();
    }

    private static (string?, string?) Named(JsonElement e) =>
        (e.GetProperty("name").GetString(), e.TryGetProperty("originalName", out var original) ? original.GetString() : null);

    private static async Task<JsonElement> GetAsync(SignedInUser actor, string url, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await actor.Client.SendAsync(request);
        var body = await response.Content.ReadAsStringAsync();
        Assert.True(response.StatusCode == HttpStatusCode.OK, body);
        return JsonDocument.Parse(body).RootElement.Clone();
    }
}
