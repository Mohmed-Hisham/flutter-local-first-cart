import 'package:equatable/equatable.dart';

/// A single async slice of a cubit state: loading flag, data, error message.
///
/// States are plain [Equatable] classes composed of one or more slices rather
/// than sealed loading/success/error unions, because a screen usually holds
/// several independent async things at once. A single sealed status forces
/// them onto one axis, so refreshing would have to erase content that is
/// already on screen.
///
/// Every transition preserves [data] unless it is explicitly replaced, which
/// is what makes "refresh while showing stale content" and "fail without
/// losing the list" expressible. In this app that matters most for the cart:
/// a failed write must never blank a cart the user can still see and edit.
class AsyncState<T> extends Equatable {
  const AsyncState({this.isLoading = false, this.data, this.error});

  const AsyncState.initial() : this();

  const AsyncState.loading({T? data}) : this(isLoading: true, data: data);

  const AsyncState.success(T data) : this(data: data);

  const AsyncState.failure(String error, {T? data})
    : this(error: error, data: data);

  final bool isLoading;
  final T? data;

  /// Display-ready message. Failures are already mapped to text by the
  /// repository boundary, so nothing above it handles an exception.
  final String? error;

  bool get hasData => data != null;
  bool get hasError => error != null;

  /// Settled with a value: not loading, no error, data present.
  bool get isSuccess => !isLoading && error == null && data != null;

  /// Nothing has been attempted yet.
  bool get isInitial => !isLoading && error == null && data == null;

  /// Starts (or restarts) a load, keeping any data already on screen.
  AsyncState<T> toLoading() =>
      AsyncState<T>(isLoading: true, data: data, error: null);

  AsyncState<T> toSuccess(T value) => AsyncState<T>(data: value);

  /// Fails while keeping current data, so the caller can decide between an
  /// error region and a transient notice over existing content.
  AsyncState<T> toFailure(String message) =>
      AsyncState<T>(data: data, error: message);

  /// Replaces the value without touching the loading/error flags — used for
  /// local mutations that must never look like a reload.
  AsyncState<T> withData(T value) =>
      AsyncState<T>(isLoading: isLoading, data: value, error: error);

  @override
  List<Object?> get props => [isLoading, data, error];
}
