/// App-wide tuning values and layout constants.
///
/// Deliberately contains no URLs, keys, or environment configuration — those
/// belong in build-time configuration, not in a file every layer imports.
/// Domain limits deliberately live in the domain — `Cart.maxQuantityPerLine`
/// is the single source of truth for how large a cart line may be, and the
/// quantity validator reads it from there rather than keeping a copy here.
abstract final class AppConstants {
  // --- Layout --------------------------------------------------------------

  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 12;
  static const double spacingLg = 16;
  static const double spacingXl = 24;
  static const double spacingXxl = 32;

  static const double cardRadius = 14;
  static const double thumbnailSmall = 36;
  static const double thumbnailMedium = 52;
}
