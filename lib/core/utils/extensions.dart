import 'package:flutter/material.dart';

/// Small ergonomic extensions used across the UI.
///
/// The bar for adding one here: it must remove genuine repetition
/// (`Theme.of(context).colorScheme` appears in nearly every widget) without
/// hiding anything a reader would need to see.
extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Replaces any visible snack bar, so a burst of messages does not queue up
  /// behind one another.
  void showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colors.errorContainer : null,
        ),
      );
  }
}

extension DateTimeX on DateTime {
  /// `2026-03-05 14:07` — sortable and unambiguous, which suits an order
  /// receipt better than a localized short date.
  String get orderTimestamp {
    final local = toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
