import '../../../mock_server/mock_server.dart';
import 'product_dto.dart';

/// Talks to the (mock) server and parses its JSON payloads into DTOs.
/// This is the only products file that knows the server exists.
class ProductsRemoteDataSource {
  const ProductsRemoteDataSource(this._server);

  final MockServer _server;

  Future<List<ProductDto>> fetchProducts() async {
    final payload = await _server.fetchProducts();
    return payload.map(ProductDto.fromJson).toList();
  }
}
