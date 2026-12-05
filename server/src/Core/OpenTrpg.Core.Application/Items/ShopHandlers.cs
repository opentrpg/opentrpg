using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.Resources;
using OpenTrpg.Core.Domain.Campaigns;
using OpenTrpg.Core.Domain.Items;
using FluentValidation;

namespace OpenTrpg.Core.Application.Items;

public sealed class ListShopsHandler(ICampaignAccess access, IShopRepository shops)
{
    public async Task<IReadOnlyList<ShopSummaryDto>> HandleAsync(Guid currentUserId, Guid campaignId, CancellationToken cancellationToken = default)
    {
        var role = await access.RequireAsync(campaignId, currentUserId, CampaignRole.Player, cancellationToken);
        var list = await shops.ListByCampaignAsync(campaignId, openOnly: !role.IsAtLeast(CampaignRole.DM), cancellationToken);
        return list
            .Select(s => new ShopSummaryDto(s.Id, s.CampaignId, s.Name, s.Description, s.IsOpen, s.BuybackPercent, s.Items.Count))
            .ToList();
    }
}

public sealed class CreateShopHandler(ICampaignAccess access, IShopRepository shops, ShopLoader loader, ShopEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task<ShopDto> HandleAsync(Guid currentUserId, Guid campaignId, CreateShopRequest request, CancellationToken cancellationToken = default)
    {
        await access.RequireAsync(campaignId, currentUserId, CampaignRole.DM, cancellationToken);
        var shop = Shop.Create(campaignId, request.Name, request.Description, request.BuybackPercent, clock.UtcNow);
        shops.Add(shop);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
        return await loader.ToDtoAsync(shop, cancellationToken);
    }
}

public sealed class GetShopHandler(ShopLoader loader)
{
    public async Task<ShopDto> HandleAsync(Guid currentUserId, Guid shopId, CancellationToken cancellationToken = default)
    {
        var loaded = await loader.LoadAsync(shopId, currentUserId, hideClosedFromPlayers: true, cancellationToken);
        return await loader.ToDtoAsync(loaded.Shop, cancellationToken);
    }
}

public sealed class UpdateShopHandler(ShopLoader loader, ShopEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task<ShopDto> HandleAsync(Guid currentUserId, Guid shopId, UpdateShopRequest request, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        var wasOpen = shop.IsOpen;
        shop.Update(request.Name, request.Description, request.IsOpen, request.BuybackPercent, clock.UtcNow);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken, wasOpen);
        return await loader.ToDtoAsync(shop, cancellationToken);
    }
}

public sealed class DeleteShopHandler(ShopLoader loader, IShopRepository shops, ShopEventPublisher events, IUnitOfWork unitOfWork)
{
    public async Task HandleAsync(Guid currentUserId, Guid shopId, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        shops.Remove(shop);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
    }
}

public sealed class AddShopItemHandler(ShopLoader loader, ShopEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task<ShopItemDto> HandleAsync(Guid currentUserId, Guid shopId, AddShopItemRequest request, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        var template = await loader.VisibleTemplateAsync(shop.CampaignId, request.TemplateId, cancellationToken);
        var items = await loader.ItemsAsync(shop.CampaignId, cancellationToken);
        var item = shop.AddItem(template?.Id, request.Overrides?.ToDomain(items) ?? ItemOverrides.None(), request.Price, request.Stock, clock.UtcNow);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
        return await loader.ItemDtoAsync(shop, item, template, cancellationToken);
    }
}

public sealed class AddShopItemsBulkHandler(ShopLoader loader, IItemTemplateRepository templates, ShopEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task<ShopDto> HandleAsync(Guid currentUserId, Guid shopId, AddShopItemsBulkRequest request, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        var loaded = (await templates.ListByIdsAsync(request.Items.Select(i => i.TemplateId).Distinct().ToList(), cancellationToken))
            .Where(t => t.CampaignId is null || t.CampaignId == shop.CampaignId)
            .ToDictionary(t => t.Id);
        if (request.Items.Any(i => !loaded.ContainsKey(i.TemplateId)))
        {
            throw ItemErrors.UnknownTemplate();
        }

        var now = clock.UtcNow;
        foreach (var entry in request.Items)
        {
            var template = loaded[entry.TemplateId];
            shop.AddItem(template.Id, ItemOverrides.None(), entry.Price ?? template.Cost ?? 0, entry.Stock, now);
        }

        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
        return await loader.ToDtoAsync(shop, cancellationToken);
    }
}

public sealed class UpdateShopItemHandler(ShopLoader loader, ShopEventPublisher events, IUnitOfWork unitOfWork)
{
    public async Task<ShopItemDto> HandleAsync(Guid currentUserId, Guid shopId, Guid shopItemId, UpdateShopItemRequest request, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        var item = shop.FindItem(shopItemId);
        var items = await loader.ItemsAsync(shop.CampaignId, cancellationToken);
        item.Update(request.Price, request.Stock.IsSet, request.Stock.Value, request.Overrides?.ToDomain(items), request.SortOrder);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
        return await loader.ToDtoAsync(shop, item, cancellationToken);
    }
}

public sealed class DeleteShopItemHandler(ShopLoader loader, ShopEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task HandleAsync(Guid currentUserId, Guid shopId, Guid shopItemId, CancellationToken cancellationToken = default)
    {
        var shop = await loader.LoadForDmAsync(shopId, currentUserId, cancellationToken);
        shop.RemoveItem(shopItemId, clock.UtcNow);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(shop, cancellationToken);
    }
}
