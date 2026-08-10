import '../../../core/errors/app_exceptions.dart';
import '../../../core/errors/failures.dart';
import '../../../core/result/result.dart';
import '../domain/product.dart';
import '../domain/products_repository.dart';
import 'products_remote_data_source.dart';

/// The catch boundary for the products feature: infrastructure exceptions
/// stop here and become [Failure]s.
class ProductsRepositoryImpl implements ProductsRepository {
  const ProductsRepositoryImpl(this._remote);

  final ProductsRemoteDataSource _remote;

  @override
  Future<Result<List<Product>>> getProducts() async {
    try {
      final dtos = await _remote.fetchProducts();
      return Success(dtos.map((dto) => dto.toEntity()).toList());
    } on NetworkException {
      return const FailureResult(NetworkFailure());
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }
}
