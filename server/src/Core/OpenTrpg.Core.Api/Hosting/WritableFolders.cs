using Microsoft.Extensions.Options;
using OpenTrpg.Core.Infrastructure.Files;

namespace OpenTrpg.Core.Api.Hosting;

public sealed class WritableFolders(IOptions<FileStorageOptions> files, ILogger<WritableFolders> logger)
{
    public IReadOnlyList<string> Folders { get; } =
        [Path.GetFullPath(files.Value.RootPath), DataProtectionSetup.KeysFolder(files.Value)];

    public string? Summary()
    {
        var blocked = Folders.Where(folder => !CanWrite(folder)).ToList();
        if (blocked.Count == 0)
        {
            return null;
        }

        return string.Join("; ", blocked.Select(folder => folder == Folders[0] ? "files folder not writable" : "key folder not writable"));
    }

    public string? Problem()
    {
        var blocked = Folders.Where(folder => !CanWrite(folder)).ToList();
        if (blocked.Count == 0)
        {
            return null;
        }

        var uid = ProcessUid();
        var owner = uid is null ? "this process" : $"process UID {uid}";
        return $"The server cannot write to {string.Join(", ", blocked)} as {owner}; give that user write access to the folder.";
    }

    public void ReportAtStart()
    {
        if (Problem() is { } problem)
        {
            logger.LogError("{Problem}", problem);
        }
    }

    private static bool CanWrite(string folder)
    {
        try
        {
            Directory.CreateDirectory(folder);
            var probe = Path.Combine(folder, $".write-probe-{Guid.NewGuid():N}");
            File.WriteAllBytes(probe, []);
            File.Delete(probe);
            return true;
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            return false;
        }
    }

    private static string? ProcessUid()
    {
        if (!OperatingSystem.IsLinux())
        {
            return null;
        }

        try
        {
            var line = File.ReadLines("/proc/self/status").FirstOrDefault(l => l.StartsWith("Uid:", StringComparison.Ordinal));
            return line?.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries).ElementAtOrDefault(1);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }
}
