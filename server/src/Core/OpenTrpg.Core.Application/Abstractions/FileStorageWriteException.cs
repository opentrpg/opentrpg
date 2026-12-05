namespace OpenTrpg.Core.Application.Abstractions;

public sealed class FileStorageWriteException(string path, Exception inner)
    : Exception($"The file storage cannot write {path}.", inner);
