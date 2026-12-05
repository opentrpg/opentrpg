using OpenTrpg.Core.Domain.Common;
using OpenTrpg.Core.Domain.Resources;

namespace OpenTrpg.Core.Domain.Items;

public enum TransactionType
{
    Purchase,

    Sale,

    StashAdd,

    StashRemove,

    StashTake,

    StashReturn,

    StashMoneyAdd,

    StashMoneySplit,
}

public sealed record TransactionItem(Guid? TemplateId, string Name)
{
    public static TransactionItem Of(Guid? templateId, ItemOverrides overrides, EffectiveItem effective) =>
        new(overrides.Name is null ? templateId : null, effective.StoredName);

    public static TransactionItem Named(string name) => new(null, name);
}

public sealed class Transaction : EntityBase
{
    private Transaction()
    {
    }

    public Guid CampaignId { get; private set; }

    public Guid? ShopId { get; private set; }

    public Guid? CharacterId { get; private set; }

    public Guid? ActorUserId { get; private set; }

    public TransactionType Type { get; private set; }

    public Guid? TemplateId { get; private set; }

    public string ItemName { get; private set; } = string.Empty;

    public int Quantity { get; private set; }

    public int Total { get; private set; }

    public DateTimeOffset At { get; private set; }

    public static Transaction Record(
        Guid campaignId,
        Guid? shopId,
        Guid? characterId,
        Guid? actorUserId,
        TransactionType type,
        TransactionItem item,
        int quantity,
        long total,
        DateTimeOffset now)
    {
        ArgumentNullException.ThrowIfNull(item);
        if (quantity < 1 || total is < 0 or > int.MaxValue)
        {
            throw DomainException.RuleViolation(Strings.TransactionAmountInvalid);
        }

        if (!Enum.IsDefined(type))
        {
            throw DomainException.RuleViolation(Strings.TransactionTypeInvalid);
        }

        return new Transaction
        {
            CampaignId = campaignId,
            ShopId = shopId,
            CharacterId = characterId,
            ActorUserId = actorUserId,
            Type = type,
            TemplateId = item.TemplateId,
            ItemName = item.Name.Length > ItemLimits.NameMaxLength ? item.Name[..ItemLimits.NameMaxLength] : item.Name,
            Quantity = quantity,
            Total = (int)total,
            At = now,
            CreatedAt = now,
        };
    }
}
