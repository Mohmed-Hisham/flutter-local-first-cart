import 'package:equatable/equatable.dart';

/// A catalog product as the client last saw it.
///
/// [stock] and [available] are a *snapshot* of server truth at fetch time —
/// they are used for immediate local rules (clamping quantities, disabling
/// the add button) but the server re-checks them during validation.
class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.unitPriceCents,
    required this.stock,
    required this.available,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;
  final int unitPriceCents;
  final int stock;
  final bool available;

  /// Symbolic image reference (e.g. "headphones"), mapped to a visual by the
  /// presentation layer. Keeps the domain free of Flutter types.
  final String icon;

  bool get canBeAdded => available && stock > 0;

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    unitPriceCents,
    stock,
    available,
    icon,
  ];
}
