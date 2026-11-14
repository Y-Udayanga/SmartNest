sealed class DirectoryRead<T> {
  const DirectoryRead();
}

final class DirectoryHit<T> extends DirectoryRead<T> {
  const DirectoryHit(this.value);

  final T value;
}

final class DirectoryMiss<T> extends DirectoryRead<T> {
  const DirectoryMiss();
}

final class DirectoryDenied<T> extends DirectoryRead<T> {
  const DirectoryDenied();
}

class ParentDirectoryException implements Exception {
  const ParentDirectoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
