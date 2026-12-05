using System.Text.Json.Nodes;

namespace OpenTrpg.Tools.SrdPack;

internal static class SrdTraitResources
{
    public static JsonObject? For(string traitIndex) => traitIndex switch
    {
        "breath-weapon" => new() { ["key"] = "breath-weapon", ["name"] = "Breath Weapon", ["max"] = 1, ["recharge"] = "ShortRest", ["timing"] = "Action" },
        "relentless-endurance" => new() { ["key"] = "relentless-endurance", ["name"] = "Relentless Endurance", ["max"] = 1, ["recharge"] = "LongRest" },
        _ => null,
    };
}
