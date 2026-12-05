using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.ContentPacks;

namespace OpenTrpg.Core.Application.Items;

public sealed class TransactionReader(ITransactionRepository transactions, IItemTemplateRepository templates, IContentTextSource texts)
{
    public async Task<TransactionDto> GetAsync(Guid id, CancellationToken cancellationToken) =>
        (await ToDtosAsync([await transactions.GetViewAsync(id, cancellationToken) ?? throw new InvalidOperationException("Saved transaction not found.")], cancellationToken)).Single();

    public async Task<IReadOnlyList<TransactionDto>> ToDtosAsync(IReadOnlyList<TransactionView> views, CancellationToken cancellationToken)
    {
        var loaded = await InventoryView.LoadTemplatesAsync(templates, views.Select(v => v.Transaction.TemplateId), cancellationToken);
        var resolved = await texts.GetAsync(cancellationToken);
        return views.Select(v => TransactionDto.From(v, InventoryView.TemplateOf(loaded, v.Transaction.TemplateId), resolved)).ToList();
    }
}
