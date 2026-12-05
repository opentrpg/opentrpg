using OpenTrpg.Core.Application.Abstractions;
using OpenTrpg.Core.Application.Abstractions.Persistence;
using OpenTrpg.Core.Application.Characters;
using OpenTrpg.Core.Application.ContentPacks;
using OpenTrpg.Core.Application.Items;
using OpenTrpg.Core.Application.Systems;
using OpenTrpg.Core.Domain.Campaigns;
using OpenTrpg.Core.Domain.Characters;

namespace OpenTrpg.Core.Application.ChangeRequests;

public sealed class ChangeRequestLoader(
    IChangeRequestRepository changeRequests,
    ICampaignAccess access,
    CampaignSystems systems,
    IItemTemplateRepository templates,
    IContentTextSource texts)
{
    public async Task<(ChangeRequestView View, CampaignRole Role)> LoadViewAsync(Guid requestId, Guid actorUserId, CancellationToken cancellationToken)
    {
        var view = (await changeRequests.ListViewsAsync(new ChangeRequestQuery(Id: requestId), cancellationToken)).SingleOrDefault()
            ?? throw CharacterErrors.ChangeRequestNotFound();
        var role = await access.GetRoleAsync(view.Request.CampaignId, actorUserId, cancellationToken)
            ?? throw CharacterErrors.ChangeRequestNotFound();
        return (view, role);
    }

    public async Task<(ChangeRequest Request, CampaignRole Role)> LoadAsync(Guid requestId, Guid actorUserId, CancellationToken cancellationToken)
    {
        var request = await changeRequests.GetByIdAsync(requestId, cancellationToken) ?? throw CharacterErrors.ChangeRequestNotFound();
        var role = await access.GetRoleAsync(request.CampaignId, actorUserId, cancellationToken)
            ?? throw CharacterErrors.ChangeRequestNotFound();
        return (request, role);
    }

    public async Task<ChangeRequestDto> ToDtoAsync(Guid requestId, CancellationToken cancellationToken) =>
        await ToDtoAsync((await changeRequests.ListViewsAsync(new ChangeRequestQuery(Id: requestId), cancellationToken)).Single(), cancellationToken);

    public async Task<ChangeRequestDto> ToDtoAsync(ChangeRequestView view, CancellationToken cancellationToken) =>
        (await ToDtosAsync(view.Request.CampaignId, [view], cancellationToken)).Single();

    public async Task<IReadOnlyList<ChangeRequestDto>> ToDtosAsync(Guid campaignId, IReadOnlyList<ChangeRequestView> views, CancellationToken cancellationToken)
    {
        var system = await systems.ForCampaignAsync(campaignId, cancellationToken);
        var stored = views.Select(v => ChangeRequestItems.Of(system, v.Request)).ToList();
        var loaded = await InventoryView.LoadTemplatesAsync(templates, stored.Select(s => s?.TemplateId), cancellationToken);
        var resolved = await texts.GetAsync(cancellationToken);
        return views
            .Select((v, i) => ChangeRequestDto.From(v, system, ChangeRequestItems.Dto(stored[i], InventoryView.TemplateOf(loaded, stored[i]?.TemplateId), resolved)))
            .ToList();
    }
}
