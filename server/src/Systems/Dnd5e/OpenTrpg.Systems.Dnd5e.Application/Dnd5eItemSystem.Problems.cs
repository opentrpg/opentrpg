using System.Text.Json.Nodes;
using OpenTrpg.Core.Application.Characters;
using OpenTrpg.Core.Application.Common;
using OpenTrpg.Core.Application.Items;
using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.Requirements;
using OpenTrpg.Core.Application.Systems;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Core.Domain.Characters;
using OpenTrpg.Core.Domain.Common;
using OpenTrpg.Core.Domain.Items;
using OpenTrpg.Systems.Dnd5e.Application.Abstractions.Persistence;
using OpenTrpg.Systems.Dnd5e.Application.Characters;
using OpenTrpg.Systems.Dnd5e.Application.Items;
using OpenTrpg.Systems.Dnd5e.Application.Resources;
using OpenTrpg.Systems.Dnd5e.Domain.Catalog;
using OpenTrpg.Systems.Dnd5e.Domain.Items;
using OpenTrpg.Systems.Dnd5e.Domain.Characters;
using OpenTrpg.Core.Application.ContentPacks;

namespace OpenTrpg.Systems.Dnd5e.Application;

public sealed partial class Dnd5eItemSystem
{
    private async Task<string?> AttunementProblemAsync(CharacterRef character, ItemTemplate template, CancellationToken cancellationToken)
    {
        var allowed = WeaponRules.Parse(template.SystemJson).AttunementClasses;
        if (allowed.Count == 0)
        {
            return null;
        }

        var loaded = await parts.LoadAsync(character, cancellationToken);
        if (loaded.Classes.Any(c => allowed.Contains(c.ClassIndex, StringComparer.Ordinal)))
        {
            return null;
        }

        var resolved = await texts.GetAsync(cancellationToken);
        var names = (await catalog.ListClassesByIndexAsync(allowed, cancellationToken))
            .ToDictionary(c => c.Index, c => SheetCatalog.NameOf(c, resolved), StringComparer.Ordinal);
        return string.Format(Strings.Dnd5eItemAttunementClasses, string.Join(", ", allowed.Select(i => names.GetValueOrDefault(i, i))));
    }

    public async Task<string?> EquipProblemAsync(CharacterRef character, CharacterItem item, IReadOnlyDictionary<Guid, ItemTemplate> templates, CancellationToken cancellationToken = default)
    {
        if (item.InstalledIn is { } installedIn)
        {
            return string.Format(Strings.ItemInstalledIn, installedIn);
        }

        if (WeaponRules.Parse(InventoryView.TemplateOf(templates, item.TemplateId)?.SystemJson).GraftSlot is not { } slot)
        {
            return null;
        }

        var other = character.Character.Items.FirstOrDefault(i => i.Id != item.Id && i.Equipped
            && string.Equals(WeaponRules.Parse(InventoryView.TemplateOf(templates, i.TemplateId)?.SystemJson).GraftSlot, slot, StringComparison.OrdinalIgnoreCase));
        return other is null
            ? null
            : string.Format(Strings.Dnd5eItemGraftSlotTaken, slot, InventoryView.Resolve(templates, other, await texts.GetAsync(cancellationToken)).Name);
    }
}
