import '../../../core/result/result.dart';
import 'product.dart';

/// Read access to the product catalog.
///
/// The presentation layer does not know (or care) that the catalog currently
/// comes from an in-process mock server.
abstract interface class ProductsRepository {
  Future<Result<List<Product>>> getProducts();
}
