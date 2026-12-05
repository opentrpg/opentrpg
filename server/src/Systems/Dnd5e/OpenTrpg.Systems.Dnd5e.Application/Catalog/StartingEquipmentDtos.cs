using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Core.Application;
using OpenTrpg.Systems.Dnd5e.Application;
using OpenTrpg.Systems.Dnd5e.Application.Abstractions.Persistence;
using OpenTrpg.Systems.Dnd5e.Application.Resources;
using OpenTrpg.Systems.Dnd5e.Domain.Catalog;
using OpenTrpg.Systems.Dnd5e.Domain.Items;

namespace OpenTrpg.Systems.Dnd5e.Application.Catalog;

public sealed record StartingEquipmentDto(
    IReadOnlyList<StartingItemDto> Fixed,
    IReadOnlyList<StartingEquipmentChoiceDto> Choices,
    StartingGoldDto? Gold,
    int? FixedGoldCp);

public sealed record StartingItemDto(string Item, Guid? TemplateId, string Name, int Quantity, IReadOnlyList<StartingItemDto>? Contents)
{
    public string? OriginalName { get; init; }
}

public sealed record StartingEquipmentChoiceDto(string Description, int Choose, IReadOnlyList<StartingEquipmentOptionDto> Options);

public sealed record StartingEquipmentOptionDto(string Label, IReadOnlyList<StartingItemDto> Items, IReadOnlyList<StartingCategoryPickDto> Categories)
{
    public IReadOnlyList<string> Proficiencies { get; init; } = [];
}

public sealed record StartingCategoryPickDto(string Category, string Name, int Choose, bool ProficientOnly = false)
{
    public string? OriginalName { get; init; }
}

public sealed record StartingGoldDto(string Dice, int Multiplier);

public sealed record EquipmentCategoryDto(string Index, string Name, IReadOnlyList<EquipmentCategoryItemDto> Items)
{
    public string? OriginalName { get; init; }
}

public sealed record EquipmentCategoryItemDto(Guid TemplateId, string Index, string Name)
{
    public string? OriginalName { get; init; }
}

internal static class StartingEquipmentResolver
{
    public static async Task<Func<StartingEquipment?, string?, StartingEquipmentDto?>> PrepareAsync(
        ICatalogRepository catalog,
        IEnumerable<StartingEquipment?> equipment,
        ContentTexts texts,
        CancellationToken cancellationToken)
    {
        var present = equipment.OfType<StartingEquipment>().ToList();
        var itemIndexes = present.SelectMany(e => e.ItemIndexes()).Distinct(StringComparer.Ordinal).ToList();
        var categoryIndexes = present.SelectMany(e => e.CategoryIndexes()).Distinct(StringComparer.Ordinal).ToList();

        var templates = (await catalog.ListCatalogItemsByIndexAsync(itemIndexes, cancellationToken))
            .OrderBy(t => t.Source == Dnd5eCatalogSources.Srd ? 0 : 1)
            .GroupBy(t => t.Index!, StringComparer.Ordinal)
            .ToDictionary(g => g.Key, g => g.First(), StringComparer.Ordinal);
        var stored = await catalog.ListEquipmentCategoriesByIndexAsync(categoryIndexes, cancellationToken);
        var categoryName = await EquipmentCategoryNames.LoadAsync(catalog, stored, texts, cancellationToken);
        var categories = stored.ToDictionary(c => c.Index, categoryName, StringComparer.Ordinal);

        StartingItemDto Item(StartingItem item, string? source)
        {
            var template = templates.GetValueOrDefault(item.Item);
            var name = template is not null
                ? texts.For(template.Source, template.LocalizedJson).Named("name", template.Name)
                : item.Name is { } own ? texts.Name(source, item.Localized, own) : new ResolvedName(item.Item, null);
            return new StartingItemDto(
                item.Item,
                template?.Id,
                name.Name,
                item.Quantity,
                item.Contents is { Count: > 0 } contents ? contents.Select(c => Item(c, source)).ToList() : null)
            {
                OriginalName = name.OriginalName,
            };
        }

        IReadOnlyList<string> ProficiencyKeysOf(string index) => templates.GetValueOrDefault(index) is { } template
            ? ProficiencyKeys.ForItem(index, template.Category == ItemCategory.Armor.Key(), template.Subcategory, template.Dnd5e.Properties)
            : ProficiencyKeys.ForItem(index, false, null, null);

        static StartingCategoryPickDto CategoryPick(StartingCategoryPick pick, ResolvedName? name) =>
            new(pick.Category, name?.Name ?? pick.Category, pick.Choose, pick.ProficientOnly) { OriginalName = name?.OriginalName };

        string Label(StartingEquipmentOption option, string? source) => texts.For(source, option.Localized).Text("label", option.Label);

        return (stored, source) => stored is null
            ? null
            : new StartingEquipmentDto(
                stored.Fixed.Select(i => Item(i, source)).ToList(),
                stored.Choices
                    .Select(c => new StartingEquipmentChoiceDto(
                        c.Description.Length > 0
                            ? texts.For(source, c.Localized).Text("description", c.Description)
                            : string.Join(Strings.CatalogEquipmentOptionsSeparator, c.Options.Select(o => Label(o, source))),
                        c.Choose,
                        c.Options
                            .Select(o => new StartingEquipmentOptionDto(
                                Label(o, source),
                                o.Items.Select(i => Item(i, source)).ToList(),
                                o.Categories.Select(k => CategoryPick(k, categories.GetValueOrDefault(k.Category))).ToList())
                            {
                                Proficiencies = o.IfProficient ? o.Items.SelectMany(i => ProficiencyKeysOf(i.Item)).Distinct(StringComparer.Ordinal).ToList() : [],
                            })
                            .ToList()))
                    .ToList(),
                stored.Gold is { } gold ? new StartingGoldDto(gold.Dice, gold.Multiplier) : null,
                stored.FixedGoldCp);
    }
}
