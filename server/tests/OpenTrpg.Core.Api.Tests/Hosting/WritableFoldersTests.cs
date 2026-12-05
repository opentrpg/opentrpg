using System.Net;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Logging;

namespace OpenTrpg.Core.Api.Tests.Hosting;

public sealed class WritableFoldersTests
{
    private const string FilesCheck = "files";

    [Fact]
    public async Task Writable_folders_keep_the_files_check_healthy()
    {
        using var factory = new ApiFactoryWithoutInitialAdmin();
        factory.CreateClient();

        var report = await factory.Services.GetRequiredService<HealthCheckService>()
            .CheckHealthAsync(check => check.Name == FilesCheck);

        Assert.Equal(HealthStatus.Healthy, report.Status);
        Assert.True(Directory.Exists(Path.Combine(factory.FilesRoot, ".dataprotection")));
        Assert.Empty(Directory.EnumerateFiles(factory.FilesRoot, ".write-probe-*", SearchOption.AllDirectories));
    }

    [Fact]
    public async Task A_folder_the_server_cannot_write_is_logged_once_and_makes_readiness_unhealthy()
    {
        var blocker = Path.GetTempFileName();
        var root = Path.Combine(blocker, "files");
        try
        {
            using var factory = new ApiFactoryWithoutInitialAdmin();
            using var blocked = factory.WithWebHostBuilder(builder => builder.UseSetting("FileStorage:RootPath", root));
            var client = blocked.CreateClient();

            var errors = factory.Logs.Entries
                .Where(e => e.Level == LogLevel.Error && e.Category == "OpenTrpg.Core.Api.Hosting.WritableFolders")
                .ToList();
            var error = Assert.Single(errors);
            Assert.Contains(root, error.Message);
            Assert.Contains(Path.Combine(root, ".dataprotection"), error.Message);
            if (OperatingSystem.IsLinux())
            {
                Assert.Matches(@"process UID \d+", error.Message);
            }

            var response = await client.GetAsync("/health/ready");
            var body = await response.Content.ReadAsStringAsync();
            Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);
            Assert.StartsWith("Unhealthy", body);
            Assert.Contains($"{FilesCheck}: files folder not writable; key folder not writable", body);
            Assert.DoesNotContain(root, body);
            Assert.DoesNotContain("UID", body);
            Assert.DoesNotContain(" at ", body);
            Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/health")).StatusCode);
        }
        finally
        {
            File.Delete(blocker);
        }
    }
}
