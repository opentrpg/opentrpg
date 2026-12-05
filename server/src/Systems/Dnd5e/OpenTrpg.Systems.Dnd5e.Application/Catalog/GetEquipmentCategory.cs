using OpenTrpg.Core.Application.ContentPacks;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Systems.Dnd5e.Application.Abstractions.Persistence;
using OpenTrpg.Systems.Dnd5e.Domain.Catalog;

namespace OpenTrpg.Systems.Dnd5e.Application.Catalog;

public sealed class GetEquipmentCategoryHandler(ICatalogRepository catalog, IContentTextSource texts)
{
    public async Task<EquipmentCategoryDto> HandleAsync(string index, CancellationToken cancellationToken = default)
    {
        var category = await catalog.GetEquipmentCategoryAsync(index, cancellationToken) ?? throw CatalogErrors.EquipmentCategoryNotFound();
        var resolved = await texts.GetAsync(cancellationToken);
        var items = (await catalog.ListCatalogItemsByIndexAsync(category.ItemIndexes, cancellationToken))
            .OrderBy(t => t.Source == Dnd5eCatalogSources.Srd ? 0 : 1)
            .GroupBy(t => t.Index!, StringComparer.Ordinal)
            .Select(g => g.First())
            .Select(t => (Template: t, Name: resolved.For(t.Source, t.LocalizedJson).Named("name", t.Name)))
            .OrderBy(x => x.Name.Name, StringComparer.CurrentCultureIgnoreCase)
            .ThenBy(x => x.Template.Index, StringComparer.Ordinal)
            .Select(x => new EquipmentCategoryItemDto(x.Template.Id, x.Template.Index!, x.Name.Name) { OriginalName = x.Name.OriginalName })
            .ToList();
        var name = (await EquipmentCategoryNames.LoadAsync(catalog, [category], resolved, cancellationToken))(category);
        return new EquipmentCategoryDto(category.Index, name.Name, items) { OriginalName = name.OriginalName };
    }
}

internal static class EquipmentCategoryNames
{
    public static async Task<Func<EquipmentCategory, ResolvedName>> LoadAsync(
        ICatalogRepository catalog,
        IReadOnlyCollection<EquipmentCategory> categories,
        ContentTexts texts,
        CancellationToken cancellationToken)
    {
        if (categories.All(c => c.Source == Dnd5eCatalogSources.Srd))
        {
            return c => new ResolvedName(c.Name, null);
        }

        var entries = (await catalog.ListReferenceEntriesAsync(ReferenceEntry.EquipmentCategories, cancellationToken))
            .GroupBy(e => (e.Source, e.Index))
            .ToDictionary(g => g.Key, g => g.First());
        return c => entries.TryGetValue((c.Source, c.Index), out var entry)
            ? texts.For(entry.Source, entry.LocalizedJson).Named("name", c.Name)
            : new ResolvedName(c.Name, null);
    }
}
