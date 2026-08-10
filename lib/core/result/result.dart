import '../errors/failures.dart';

/// The return type of every repository method.
///
/// Forces callers (cubits) to handle both outcomes explicitly — there is no
/// way to get the value out without acknowledging the failure branch.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;

  /// Folds both branches into a single value.
  R when<R>({
    required R Function(T value) success,
    required R Function(Failure failure) failure,
  }) {
    return switch (this) {
      Success<T>(value: final v) => success(v),
      FailureResult<T>(failure: final f) => failure(f),
    };
  }
}

class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;
}
