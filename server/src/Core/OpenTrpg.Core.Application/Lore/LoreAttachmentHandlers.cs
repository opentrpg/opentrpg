using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.Files;
using OpenTrpg.Core.Domain.Files;
using OpenTrpg.Core.Application.Resources;

namespace OpenTrpg.Core.Application.Lore;

public sealed class AddLoreAttachmentHandler(LoreLoader loader, CampaignFileGuard fileGuard, LoreEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task<LoreAttachmentDto> HandleAsync(Guid currentUserId, Guid entryId, AddLoreAttachmentRequest request, CancellationToken cancellationToken = default)
    {
        var entry = await loader.LoadForDmAsync(entryId, currentUserId, cancellationToken);
        var file = await fileGuard.RequireAsync(
            entry.CampaignId, request.FileId, FileKind.LoreAttachment, "fileId", Strings.LoreAttachmentInvalidFile, imageOnly: false, cancellationToken);

        var attachment = entry.AddAttachment(file.Id, request.Caption, clock.UtcNow);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(entry, cancellationToken);
        return LoreAttachmentDto.From(attachment, file);
    }
}

public sealed class DeleteLoreAttachmentHandler(LoreLoader loader, FileCleanup cleanup, LoreEventPublisher events, IUnitOfWork unitOfWork, IDateTimeProvider clock)
{
    public async Task HandleAsync(Guid currentUserId, Guid entryId, Guid attachmentId, CancellationToken cancellationToken = default)
    {
        var entry = await loader.LoadForDmAsync(entryId, currentUserId, cancellationToken);
        var fileId = entry.FindAttachment(attachmentId).FileId;
        entry.RemoveAttachment(attachmentId, clock.UtcNow);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        await events.UpdatedAsync(entry, cancellationToken);
        await cleanup.ReleaseAsync([fileId], cancellationToken);
    }
}
