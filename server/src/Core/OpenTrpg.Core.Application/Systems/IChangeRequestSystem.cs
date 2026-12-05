using System.Text.Json;
using System.Text.Json.Nodes;
using OpenTrpg.Core.Application.ChangeRequests;

namespace OpenTrpg.Core.Application.Systems;

public interface IChangeRequestSystem
{
    IReadOnlyList<string> Types { get; }

    string? TypeLabel(string type);

    StoredItemName? ItemOf(string type, JsonElement payload);

    Task<JsonObject?> SnapshotAsync(CharacterRef character, string type, JsonElement payload, CancellationToken cancellationToken = default);

    Task ApplyAsync(CharacterRef character, string type, JsonElement payload, DateTimeOffset now, CancellationToken cancellationToken = default);
}
