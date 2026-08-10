/// Infrastructure-level exceptions thrown by data sources.
///
/// These are internal to the data layer: repositories catch them and convert
/// them into [Failure]s. They must never escape a repository.
library;

/// Thrown by the local (Hive) data sources when a read/write fails.
class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Thrown by the mock server transport when the "network" is down.
class NetworkException implements Exception {
  const NetworkException([this.message = 'Network unreachable']);

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

/// Thrown by the mock server for requests it rejects outright
/// (e.g. validating an empty cart).
class BadRequestException implements Exception {
  const BadRequestException(this.message);

  final String message;

  @override
  String toString() => 'BadRequestException: $message';
}
