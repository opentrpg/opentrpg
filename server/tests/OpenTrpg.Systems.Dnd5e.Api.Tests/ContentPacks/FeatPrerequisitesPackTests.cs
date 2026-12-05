using System.Net;
using System.Net.Http.Json;
using System.Text;
using OpenTrpg.Core.Api.Tests;
using OpenTrpg.Core.Api.Tests.Items;
using OpenTrpg.Systems.Dnd5e.Application.Characters;

namespace OpenTrpg.Systems.Dnd5e.Api.Tests.ContentPacks;

public class FeatPrerequisitesPackTests(CatalogApiFactory factory) : IClassFixture<CatalogApiFactory>
{
    private const string Id = "example-prereq";

    private const string Pact = Id + "-pact";

    private const string Arcane = Id + "-arcane";

    private const string Caster = Id + "-caster";

    private const string PactAdept = Id + "-pact-adept";

    private const string ArcaneAdept = Id + "-arcane-adept";

    private const string Pack = """
        {"formatVersion":1,"system":"dnd5e","id":"example-prereq","name":"Example Prerequisites","version":"1.0.0",
         "optionalRules":[{"index":"example-prereq-starter","kind":"starterFeats","name":"Starter feats","description":["Fictitious."]}],
         "feats":[
           {"index":"example-prereq-pact","name":"Pact Spark","starter":true,"description":["Fictitious."],"prerequisites":{"classFeature":"pactMagic"}},
           {"index":"example-prereq-arcane","name":"Arcane Spark","starter":true,"description":["Fictitious."],"prerequisites":{"classFeature":"spellcasting"}},
           {"index":"example-prereq-caster","name":"Caster Spark","starter":true,"description":["Fictitious."],"prerequisites":{"spellcasting":true}},
           {"index":"example-prereq-pact-adept","name":"Pact Adept","description":["Fictitious."],"prerequisites":{"classFeature":"pactMagic"}},
           {"index":"example-prereq-arcane-adept","name":"Arcane Adept","description":["Fictitious."],"prerequisites":{"classFeature":"spellcasting"}}]}
        """;

    private static readonly object Scores = new { str = 10, dex = 12, con = 14, @int = 14, wis = 10, cha = 16 };

    [Theory]
    [InlineData("warlock", new[] { Pact, Caster }, new[] { Arcane })]
    [InlineData("wizard", new[] { Arcane, Caster }, new[] { Pact })]
    [InlineData("fighter", new string[0], new[] { Pact, Arcane, Caster })]
    public async Task The_starter_feat_choice_offers_only_feats_whose_prerequisites_the_draft_meets(string classIndex, string[] met, string[] unmet)
    {
        var s = await ScenarioAsync();
        var draft = await DraftAsync(s, classIndex);

        var options = (await OriginAsync(s, draft)).Choices.Single(c => c.Key == "campaign.starterFeat").Options;

        Assert.All(met, index => Assert.True(options.Single(o => o.Index == index).Eligible, index));
        Assert.All(unmet, index => Assert.NotNull(Assert.Single(options, o => o.Index == index && !o.Eligible).Reason));
    }

    [Fact]
    public async Task A_level_one_warlock_keeps_a_pact_starter_feat_valid_and_cannot_take_a_non_pact_one()
    {
        var s = await ScenarioAsync();
        var draft = await DraftAsync(s, "warlock");
        var url = $"{ItemTestHelpers.Dnd5eCharacterUrl(draft)}/origin-choices";

        var saved = await s.Player.Client.PutAsJsonAsync(url, Starter(Pact));
        Assert.True(saved.StatusCode == HttpStatusCode.OK, await saved.Content.ReadAsStringAsync());
        Assert.Empty((await s.Player.GetCharacterAsync(draft)).InvalidChoices);

        var refused = await s.Player.Client.PutAsJsonAsync(url, Starter(Arcane));
        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
    }

    [Theory]
    [InlineData("warlock", PactAdept, ArcaneAdept)]
    [InlineData("wizard", ArcaneAdept, PactAdept)]
    public async Task Level_up_offers_a_feat_only_when_its_class_feature_prerequisite_is_met(string classIndex, string met, string unmet)
    {
        var s = await ScenarioAsync();
        var hero = await ContentPackCreationTests.DraftAsync(s, classIndex, 3, Scores);
        await ContentPackCreationTests.GrantAsync(s, hero.Id);

        var plan = await ContentPackCreationTests.PlanAsync(s.Player, hero.Id);
        var feat = plan.Choices.Single(c => c.Kind == "AsiOrFeat");

        Assert.True(feat.Options.Single(o => o.Index == met).Eligible);
        Assert.NotNull(Assert.Single(feat.Options, o => o.Index == unmet && !o.Eligible).Reason);
        var answers = ContentPackCreationTests.Answers(plan, hero, c => c.Key == feat.Key ? new { key = c.Key, selected = new { feat = met } } : null);
        var leveled = await ContentPackCreationTests.ApplyAsync(s.Player, hero.Id, new { classIndex, hitPointsRolled = 5, choices = answers });
        Assert.Empty(leveled.InvalidChoices);
    }

    private async Task<CampaignScenario> ScenarioAsync()
    {
        var admin = await factory.CreateAdminClientAsync();
        var import = await admin.PostAsync("/api/v1/admin/content-packs?confirm=true", new StringContent(Pack, Encoding.UTF8, "application/json"));
        Assert.True(import.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, await import.Content.ReadAsStringAsync());
        var s = await factory.CreateCampaignScenarioAsync();
        await s.EnablePacksAsync(Id);
        var rules = await s.Dm.Client.PutAsJsonAsync(
            $"/api/v1/systems/dnd5e/campaigns/{s.CampaignId}/rules",
            new { optionalRules = new[] { new { index = $"{Id}-starter", enabled = true } } });
        Assert.Equal(HttpStatusCode.OK, rules.StatusCode);
        return s;
    }

    private static async Task<Guid> DraftAsync(CampaignScenario s, string classIndex)
    {
        var draft = await s.Player.CreateCharacterAsync(s.CampaignId, classIndex);
        var patch = await s.Player.Client.PatchAsJsonAsync($"{ItemTestHelpers.Dnd5eCharacterUrl(draft.Id)}/sheet", new
        {
            raceIndex = "human",
            classes = new[] { new { classIndex, level = 1 } },
            baseAbilities = Scores,
            applyRacialBonuses = false,
        });
        Assert.True(patch.StatusCode == HttpStatusCode.OK, await patch.Content.ReadAsStringAsync());
        return draft.Id;
    }

    private static async Task<OriginChoicesDto> OriginAsync(CampaignScenario s, Guid id) =>
        (await s.Player.Client.GetFromJsonAsync<OriginChoicesDto>($"{ItemTestHelpers.Dnd5eCharacterUrl(id)}/origin-choices"))!;

    private static object Starter(string feat) =>
        new { choices = new object[] { new { key = "campaign.starterFeat", selected = new { feat } } } };
}
