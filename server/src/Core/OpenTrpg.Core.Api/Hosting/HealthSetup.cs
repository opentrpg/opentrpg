using System.Text;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.Extensions.Diagnostics.HealthChecks;

namespace OpenTrpg.Core.Api.Hosting;

public static class HealthSetup
{
    public const string ReadyTag = "ready";
    public const string FilesCheck = "files";
    private const string ReasonTag = "reason";

    public static IServiceCollection AddAppHealthChecks(this IServiceCollection services, string connectionString)
    {
        services.AddSingleton<WritableFolders>();
        services
            .AddHealthChecks()
            .AddNpgSql(connectionString, name: "postgres", tags: [ReadyTag])
            .AddCheck<WritableFoldersHealthCheck>(FilesCheck, tags: [ReadyTag, ReasonTag]);

        return services;
    }

    public static WebApplication MapAppHealthChecks(this WebApplication app)
    {
        app.MapHealthChecks("/health", new HealthCheckOptions { Predicate = _ => false });
        app.MapHealthChecks("/health/ready", new HealthCheckOptions
        {
            Predicate = check => check.Tags.Contains(ReadyTag),
            ResponseWriter = WriteReadyAsync,
        });

        return app;
    }

    private static Task WriteReadyAsync(HttpContext context, HealthReport report)
    {
        var text = new StringBuilder(report.Status.ToString());
        foreach (var (name, entry) in report.Entries)
        {
            if (entry.Status != HealthStatus.Healthy && entry.Tags.Contains(ReasonTag))
            {
                text.Append('\n').Append(name).Append(": ").Append(entry.Description);
            }
        }

        context.Response.ContentType = "text/plain";
        return context.Response.WriteAsync(text.ToString());
    }
}

public sealed class WritableFoldersHealthCheck(WritableFolders folders) : IHealthCheck
{
    public Task<HealthCheckResult> CheckHealthAsync(HealthCheckContext context, CancellationToken cancellationToken = default) =>
        Task.FromResult(folders.Summary() is { } problem ? HealthCheckResult.Unhealthy(problem) : HealthCheckResult.Healthy());
}
