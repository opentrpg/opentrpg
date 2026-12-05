using System.Net;
using System.Net.Http.Json;
using System.Text;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Systems.Dnd5e.Application.Characters;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public class OriginFeatPrerequisitesPackTests(CatalogApiFactory factory) : IClassFixture<CatalogApiFactory>
{
    private const string Id = "example-origin";

    private const string Arcane = Id + "-arcane";

    private const string Free = Id + "-free";

    private const string Key = "race.feat";

    private const string Pack = """
        {"formatVersion":1,"system":"dnd5e","id":"example-origin","name":"Example Origin Feats","version":"1.0.0",
         "races":[{"index":"example-origin-folk","name":"Example Folk","speed":30,"size":"Medium","languages":["Common"],
           "choices":{"feats":{"choose":1,"setId":"example-origin-gifts"}}}],
         "optionSets":[{"setId":"example-origin-gifts","name":"Example Gifts","options":[
           {"index":"example-origin-arcane","name":"Arcane Gift","description":["Fictitious."],"prerequisites":{"classFeature":"spellcasting"}},
           {"index":"example-origin-free","name":"Free Gift","description":["Fictitious."]}]}]}
        """;

    [Theory]
    [InlineData("wizard", true)]
    [InlineData("fighter", false)]
    public async Task A_race_feat_is_offered_only_when_the_draft_meets_its_class_prerequisite(string classIndex, bool met)
    {
        var s = await ScenarioAsync();
        var draft = await DraftAsync(s, classIndex);

        var options = (await s.Player.Client.GetFromJsonAsync<OriginChoicesDto>(Url(draft)))!.Choices.Single(c => c.Key == Key).Options;

        Assert.True(options.Single(o => o.Index == Free).Eligible);
        var arcane = options.Single(o => o.Index == Arcane);
        Assert.Equal(met, arcane.Eligible);
        Assert.Equal(met, arcane.Reason is null);
    }

    [Theory]
    [InlineData("wizard", HttpStatusCode.OK)]
    [InlineData("fighter", HttpStatusCode.BadRequest)]
    public async Task Creation_never_keeps_a_race_feat_that_the_sheet_flags(string classIndex, HttpStatusCode expected)
    {
        var s = await ScenarioAsync();
        var draft = await DraftAsync(s, classIndex);

        var saved = await s.Player.Client.PutAsJsonAsync(Url(draft), new { choices = new object[] { new { key = Key, selected = new { feat = Arcane } } } });

        Assert.Equal(expected, saved.StatusCode);
        Assert.Empty((await s.Player.GetCharacterAsync(draft)).InvalidChoices);
    }

    private async Task<CampaignScenario> ScenarioAsync()
    {
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(Pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, await import.Content.ReadAsStringAsync());
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync(Id);
        return s;
    }

    private static async Task<Guid> DraftAsync(CampaignScenario s, string classIndex)
    {
        var draft = await s.Player.CreateCharacterAsync(s.CampaignId, classIndex);
        var patch = await s.Player.Client.PatchAsJsonAsync($"{ItemTestHelpers.Dnd5eCharacterUrl(draft.Id)}/sheet", new
        {
            raceIndex = "example-origin-folk",
            classes = new[] { new { classIndex, level = 1 } },
            baseAbilities = new { str = 12, dex = 12, con = 14, @int = 15, wis = 10, cha = 10 },
            applyRacialBonuses = false,
        });
        Assert.True(patch.StatusCode == HttpStatusCode.OK, await patch.Content.ReadAsStringAsync());
        return draft.Id;
    }

    private static string Url(Guid id) => $"{ItemTestHelpers.Dnd5eCharacterUrl(id)}/origin-choices";
}
