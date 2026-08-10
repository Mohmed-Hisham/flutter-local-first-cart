import 'package:equatable/equatable.dart';

/// A domain-level description of something that went wrong.
///
/// Failures are the only error representation that crosses the repository
/// boundary — raw exceptions never reach cubits or widgets.
sealed class Failure extends Equatable {
  const Failure(this.message);

  /// Human-readable, safe to show in the UI.
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Local persistence (Hive) could not be read or written.
class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Could not access local storage.']);
}

/// The (mock) server could not be reached.
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Could not reach the server. Check your connection.',
  ]);
}

/// The server rejected the request as invalid (e.g. empty cart checkout).
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Anything unexpected. Carries a generic message so internals never leak
/// into the UI.
class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong.']);
}
