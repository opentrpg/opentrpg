using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Nodes;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Core.Application.Characters;
using OpenTrpg.Core.Application.Common;
using OpenTrpg.Core.Application.Items;
using OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.Entities;

public partial class EntitySlotEndpointsTests
{
    private const string Pike = "Gleam Pike";

    private const string PikeEs = "Pica centelleante";

    [Fact]
    public async Task Installed_pack_items_are_named_in_the_request_language()
    {
        var s = await ScenarioAsync();
        var hero = await MechanicAsync(s);
        var vehicle = Assert.Single((await OkAsync<CharacterDetailDto>(s.Player.Client.PostAsJsonAsync(Url(hero.Id), new { key = Vehicle }))).System().Entities!);
        var pike = await PackItemAsync(s, hero.Id, Pike);
        var dagger = await PackItemAsync(s, hero.Id, "Gleam Dagger");
        var install = $"{Url(hero.Id)}/{vehicle.Id}/slots/brazo/install";

        using var spanishInstall = new HttpRequestMessage(HttpMethod.Post, install) { Content = JsonContent.Create(new { itemId = pike }) };
        spanishInstall.Headers.TryAddWithoutValidation("Accept-Language", "es");
        var armed = await OkAsync<JsonElement>(s.Player.Client.SendAsync(spanishInstall));
        Assert.Equal(PikeEs, armed.GetProperty("slots")[0].GetProperty("items")[0].GetProperty("name").GetString());
        Assert.Contains("Daga centelleante", await InstallTextAsync(s.Player, install, dagger, "es"), StringComparison.Ordinal);
        Assert.Contains("Gleam Dagger", await InstallTextAsync(s.Player, install, dagger, "en"), StringComparison.Ordinal);

        Assert.Equal(HttpStatusCode.OK, (await s.Player.Client.PostAsync($"{Url(hero.Id)}/{vehicle.Id}/seats/mando/enter", null)).StatusCode);
        var es = await LocalizedPrerequisiteReasonsTests.GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero.Id), "es");
        Assert.Contains(es.GetProperty("combat").GetProperty("attacks").EnumerateArray(), a => a.GetProperty("name").GetString() == PikeEs);
        var en = await LocalizedPrerequisiteReasonsTests.GetAsync(s.Player, ItemTestHelpers.CharacterUrl(hero.Id), "en");
        Assert.Contains(en.GetProperty("combat").GetProperty("attacks").EnumerateArray(), a => a.GetProperty("name").GetString() == Pike);
    }

    private static JsonObject GleamPike() => GleamWeapon("pica", Pike, PikeEs, "martial");

    private static JsonObject GleamWeapon(string key, string name, string spanish, string category) => new()
    {
        ["index"] = $"{PackId}-{key}",
        ["name"] = name,
        ["costCp"] = 500,
        ["description"] = new JsonArray("A bright weapon."),
        ["localized"] = new JsonObject { ["es"] = new JsonObject { ["name"] = spanish } },
        ["weapon"] = new JsonObject { ["category"] = category, ["range"] = "melee", ["damage"] = "1d10", ["damageType"] = "piercing", ["properties"] = new JsonArray() },
    };

    private static async Task<Guid> PackItemAsync(CampaignScenario s, Guid heroId, string name)
    {
        var page = await s.Player.Client.GetFromJsonAsync<PagedResult<ItemSummaryDto>>(
            $"/api/v1/systems/dnd5e/catalog/items?search={Uri.EscapeDataString(name)}&pageSize=50&campaignId={s.CampaignId}");
        return (await s.Dm.AddItemAsync(heroId, new { templateId = page!.Items.First(i => i.Name == name).Id, quantity = 1 })).Id;
    }

    private static async Task<string> InstallTextAsync(SignedInUser user, string url, Guid itemId, string language)
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, url) { Content = JsonContent.Create(new { itemId }) };
        request.Headers.TryAddWithoutValidation("Accept-Language", language);
        var response = await user.Client.SendAsync(request);
        var text = await response.Content.ReadAsStringAsync();
        Assert.False(response.IsSuccessStatusCode, text);
        return text;
    }
}
