/// Prices are stored as integer cents everywhere (entities, DTOs, storage)
/// to avoid floating-point drift in totals. Formatting to a display string
/// happens only at the UI edge, through this helper.
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final dollars = abs ~/ 100;
  final remainder = (abs % 100).toString().padLeft(2, '0');
  return '$sign\$$dollars.$remainder';
}
