import 'package:flutter/material.dart';

import '../state/async_state.dart';
import 'status_view.dart';

/// Renders an [AsyncState] as loading / error / empty / content, so no screen
/// re-implements that four-way branch — and, more importantly, so no screen
/// can forget one of the four.
///
/// The precedence rules encode how the app is meant to behave:
/// - an error only takes over the screen when there is **no data to show**;
///   a failure on top of existing content is the caller's business (this app
///   surfaces those as a snack bar or an inline warning instead),
/// - the same applies to loading, so a refresh never blanks visible content.
class GenericStateBuilder<T> extends StatelessWidget {
  const GenericStateBuilder({
    super.key,
    required this.state,
    required this.builder,
    this.onRetry,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyBuilder,
    this.isEmpty,
    this.errorIcon = Icons.error_outline_rounded,
    this.errorTitle = 'Something went wrong',
    this.retryLabel = 'Retry',
  });

  final AsyncState<T> state;
  final Widget Function(BuildContext context, T data) builder;

  /// Shown as the action on the default error view; omit for no retry.
  final VoidCallback? onRetry;

  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext context, String error)? errorBuilder;
  final WidgetBuilder? emptyBuilder;

  /// Lets a caller declare what "empty" means for its own data type
  /// (an empty list, a cart with no lines) without this widget knowing.
  final bool Function(T data)? isEmpty;

  final IconData errorIcon;
  final String errorTitle;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final data = state.data;
    final error = state.error;

    if (error != null && data == null) {
      return errorBuilder?.call(context, error) ??
          StatusView(
            icon: errorIcon,
            title: errorTitle,
            message: error,
            actionLabel: onRetry == null ? null : retryLabel,
            onAction: onRetry,
          );
    }

    if (data == null) {
      if (state.isLoading) {
        return loadingBuilder?.call(context) ??
            const Center(child: CircularProgressIndicator());
      }
      return emptyBuilder?.call(context) ?? const SizedBox.shrink();
    }

    if (isEmpty?.call(data) ?? false) {
      return emptyBuilder?.call(context) ?? const SizedBox.shrink();
    }

    return builder(context, data);
  }
}
