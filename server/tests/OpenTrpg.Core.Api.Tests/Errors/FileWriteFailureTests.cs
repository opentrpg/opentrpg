using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using OpenTrpg.Core.Api.Tests.Content;

namespace OpenTrpg.Core.Api.Tests.Errors;

public sealed class FileWriteFailureTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task An_upload_the_server_cannot_write_answers_500_naming_the_folder_permissions()
    {
        var admin = await factory.CreateAdminClientAsync();
        var blocker = Path.GetTempFileName();
        try
        {
            using var blocked = factory.WithWebHostBuilder(builder => builder.UseSetting("FileStorage:RootPath", Path.Combine(blocker, "files")));
            var client = blocked.CreateClient();
            client.DefaultRequestHeaders.Authorization = admin.DefaultRequestHeaders.Authorization;

            var response = await client.UploadAsync(ContentTestHelpers.Pdf(), "LibraryDocument", fileName: "rules.pdf");

            Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
            Assert.Equal("application/problem+json", response.Content.Headers.ContentType?.MediaType);
            var problem = (await response.Content.ReadFromJsonAsync<ProblemDetails>())!;
            Assert.Equal(
                (500, "Unexpected error.", "The server cannot write its files; the administrator must check the folder permissions."),
                (problem.Status, problem.Title, problem.Detail));

            client.DefaultRequestHeaders.Add("Accept-Language", "es");
            var spanish = (await (await client.UploadAsync(ContentTestHelpers.Pdf(), "LibraryDocument", fileName: "rules.pdf"))
                .Content.ReadFromJsonAsync<ProblemDetails>())!;
            Assert.Equal("El servidor no puede escribir sus archivos; el administrador debe revisar los permisos de la carpeta.", spanish.Detail);
        }
        finally
        {
            File.Delete(blocker);
        }
    }
}
