using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.DataProtection.KeyManagement;
using Microsoft.AspNetCore.DataProtection.Repositories;
using Microsoft.Extensions.Options;
using OpenTrpg.Core.Infrastructure.Files;

namespace OpenTrpg.Core.Api.Hosting;

public static class DataProtectionSetup
{
    public static IServiceCollection AddAppDataProtection(this IServiceCollection services)
    {
        services.AddDataProtection().SetApplicationName("opentrpg");
        services.AddOptions<KeyManagementOptions>().Configure<IOptions<FileStorageOptions>, ILoggerFactory>((options, files, loggers) =>
            options.XmlRepository = new FileSystemXmlRepository(new DirectoryInfo(KeysFolder(files.Value)), loggers));

        return services;
    }

    public static string KeysFolder(FileStorageOptions files) =>
        Path.Combine(Path.GetFullPath(files.RootPath), ".dataprotection");
}
