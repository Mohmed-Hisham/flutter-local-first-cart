import '../domain/product.dart';

/// Wire-format representation of a product. All fields are nullable because
/// the payload is untrusted; defaults are applied when mapping to the entity.
class ProductDto {
  const ProductDto({
    this.id,
    this.name,
    this.description,
    this.unitPriceCents,
    this.stock,
    this.available,
    this.icon,
  });

  factory ProductDto.fromJson(Map<String, dynamic> json) => ProductDto(
    id: json['id'] as String?,
    name: json['name'] as String?,
    description: json['description'] as String?,
    unitPriceCents: json['unitPriceCents'] as int?,
    stock: json['stock'] as int?,
    available: json['available'] as bool?,
    icon: json['icon'] as String?,
  );

  final String? id;
  final String? name;
  final String? description;
  final int? unitPriceCents;
  final int? stock;
  final bool? available;
  final String? icon;

  Product toEntity() => Product(
    id: id ?? '',
    name: name ?? 'Unknown product',
    description: description ?? '',
    unitPriceCents: unitPriceCents ?? 0,
    stock: stock ?? 0,
    available: available ?? false,
    icon: icon ?? 'generic',
  );
}
