using System.Text.Json;
using OpenTrpg.Core.Application.Systems;
using OpenTrpg.Core.Domain.Catalog;
using OpenTrpg.Core.Domain.Characters;

namespace OpenTrpg.Core.Application.ChangeRequests;

public sealed record ChangeRequestItemDto(string Name, string? OriginalName, string? Index);

public sealed record StoredItemName(Guid? TemplateId, string Name);

public static class ChangeRequestItems
{
    public static StoredItemName? Of(IGameSystem system, ChangeRequest request)
    {
        ArgumentNullException.ThrowIfNull(system);
        ArgumentNullException.ThrowIfNull(request);
        if (Parse(request.PayloadJson) is not { } payload)
        {
            return null;
        }

        return request.Type switch
        {
            ChangeRequestTypes.RemoveItem => Named(GuidOf(payload, "templateId"), TextOf(payload, "itemName")),
            ChangeRequestTypes.AddItem or ChangeRequestTypes.CustomItem => Added(payload, Parse(request.BeforeJson)),
            _ => system.ChangeRequests.ItemOf(request.Type, payload),
        };
    }

    public static ChangeRequestItemDto? Dto(StoredItemName? stored, ItemTemplate? template, ContentTexts texts)
    {
        ArgumentNullException.ThrowIfNull(texts);
        if (template is null)
        {
            return stored is null ? null : new ChangeRequestItemDto(stored.Name, null, null);
        }

        var name = texts.For(template.Source, template.LocalizedJson).Named("name", template.Name);
        return new ChangeRequestItemDto(name.Name, name.OriginalName, template.Index);
    }

    private static StoredItemName? Added(JsonElement payload, JsonElement? before)
    {
        var overridden = payload.TryGetProperty("overrides", out var overrides) && overrides.ValueKind == JsonValueKind.Object ? TextOf(overrides, "name") : null;
        if (overridden is not null)
        {
            return Named(null, overridden);
        }

        var template = before is { } b && b.TryGetProperty("template", out var t) && t.ValueKind == JsonValueKind.Object ? TextOf(t, "name") : null;
        return Named(GuidOf(payload, "templateId"), template);
    }

    private static StoredItemName? Named(Guid? templateId, string? name) =>
        templateId is null && string.IsNullOrWhiteSpace(name) ? null : new StoredItemName(templateId, name ?? string.Empty);

    private static JsonElement? Parse(string? json)
    {
        if (string.IsNullOrWhiteSpace(json))
        {
            return null;
        }

        try
        {
            using var document = JsonDocument.Parse(json);
            return document.RootElement.ValueKind == JsonValueKind.Object ? document.RootElement.Clone() : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static string? TextOf(JsonElement element, string name) =>
        element.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String ? value.GetString() : null;

    private static Guid? GuidOf(JsonElement element, string name) =>
        element.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String && value.TryGetGuid(out var id) ? id : null;
}
