import '../../../mock_server/mock_server.dart';
import '../domain/cart.dart';
import 'cart_validation_dto.dart';

/// Serialises the cart into the server's request shape and parses responses.
class CartRemoteDataSource {
  const CartRemoteDataSource(this._server);

  final MockServer _server;

  Future<CartValidationDto> validate(Cart cart) async {
    final response = await _server.validateCart(_requestBody(cart));
    return CartValidationDto.fromJson(response);
  }

  Future<PlaceOrderDto> placeOrder(Cart cart) async {
    final response = await _server.placeOrder(_requestBody(cart));
    return PlaceOrderDto.fromJson(response);
  }

  /// Only what the server needs to make a decision: the identity, the amount,
  /// and the price the client believes — the last one is what makes price
  /// drift detectable.
  Map<String, dynamic> _requestBody(Cart cart) => {
    'items': [
      for (final item in cart.items)
        {
          'productId': item.productId,
          'quantity': item.quantity,
          'unitPriceCents': item.unitPriceCents,
        },
    ],
  };
}

class PlaceOrderDto {
  const PlaceOrderDto({required this.accepted, this.orderId, this.validation});

  factory PlaceOrderDto.fromJson(Map<String, dynamic> json) {
    final validation = json['validation'] as Map<String, dynamic>?;
    return PlaceOrderDto(
      accepted: json['accepted'] as bool? ?? false,
      orderId: json['orderId'] as String?,
      validation: validation == null
          ? null
          : CartValidationDto.fromJson(validation),
    );
  }

  final bool accepted;
  final String? orderId;
  final CartValidationDto? validation;
}
