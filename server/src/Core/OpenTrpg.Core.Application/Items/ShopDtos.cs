using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Core.Domain.Items;
using OpenTrpg.Core.Application.Systems;

namespace OpenTrpg.Core.Application.Items;

public sealed record ShopItemDto(
    Guid Id,
    Guid? TemplateId,
    int Price,
    int? Stock,
    int SortOrder,
    ItemOverridesDto Overrides,
    EffectiveItemDto Effective)
{
    public static ShopItemDto From(ShopItem item, ItemTemplate? template, IItemSystem items, ContentTexts texts) => new(
        item.Id,
        item.TemplateId,
        item.Price,
        item.Stock,
        item.SortOrder,
        ItemOverridesDto.From(item.Overrides, items),
        EffectiveItemDto.From(EffectiveItem.Resolve(template, item.Overrides, texts), items));
}

public sealed record ShopDto(
    Guid Id,
    Guid CampaignId,
    string Name,
    string? Description,
    bool IsOpen,
    int BuybackPercent,
    IReadOnlyList<ShopItemDto> Items);

public sealed record ShopSummaryDto(Guid Id, Guid CampaignId, string Name, string? Description, bool IsOpen, int BuybackPercent, int ItemCount);

public sealed record TransactionDto(
    Guid Id,
    Guid? ShopId,
    string? ShopName,
    Guid? CharacterId,
    string? CharacterName,
    Guid? ActorUserId,
    string? ActorDisplayName,
    string Type,
    string ItemName,
    int Quantity,
    int Total,
    DateTimeOffset At)
{
    public string? ItemOriginalName { get; init; }

    public string? ItemIndex { get; init; }

    public static TransactionDto From(TransactionView view, ItemTemplate? template, ContentTexts texts)
    {
        var t = view.Transaction;
        var name = template is null ? null : texts.For(template.Source, template.LocalizedJson).Named("name", template.Name);
        return new TransactionDto(
            t.Id, t.ShopId, view.ShopName, t.CharacterId, view.CharacterName, t.ActorUserId, view.ActorDisplayName,
            t.Type.ToString(), name?.Name ?? t.ItemName, t.Quantity, t.Total, t.At)
        {
            ItemOriginalName = name?.OriginalName,
            ItemIndex = template?.Index,
        };
    }
}

public sealed record TradeResultDto(InventoryDto Inventory, TransactionDto Transaction);
