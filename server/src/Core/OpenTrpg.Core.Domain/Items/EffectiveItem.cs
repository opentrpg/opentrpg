using System.Text.Json.Nodes;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Core.Domain.Resources;

namespace OpenTrpg.Core.Domain.Items;

public sealed record EffectiveItem
{
    public static string UnnamedItem => Strings.UnnamedItem;

    private readonly string? _storedName;

    public required string Name { get; init; }

    public string StoredName { get => _storedName ?? Name; init => _storedName = value; }

    public string? Category { get; init; }

    public string? Subcategory { get; init; }

    public decimal? Weight { get; init; }

    public IReadOnlyList<string> Description { get; init; } = [];

    public JsonObject System { get; init; } = [];

    public bool IsCustom { get; init; }

    public static EffectiveItem Resolve(ItemTemplate? template, ItemOverrides overrides, ContentTexts? texts = null)
    {
        ArgumentNullException.ThrowIfNull(overrides);
        var shown = template is null || texts is null ? null : texts.For(template.Source, template.LocalizedJson);

        return new EffectiveItem
        {
            Name = overrides.Name ?? (template is null ? UnnamedItem : shown?.Text("name", template.Name) ?? template.Name),
            StoredName = overrides.Name ?? template?.Name ?? UnnamedItem,
            Category = overrides.Category ?? template?.Category,
            Subcategory = string.IsNullOrEmpty(template?.Subcategory) ? null : template.Subcategory,
            Weight = overrides.Weight ?? template?.Weight,
            Description = overrides.Description ?? (template is null ? [] : shown?.Paragraphs("description", template.Description) ?? template.Description),
            System = SystemData.Merge(SystemData.Parse(template?.SystemJson), SystemData.Parse(overrides.SystemJson)),
            IsCustom = template is null || !overrides.IsEmpty,
        };
    }
}
