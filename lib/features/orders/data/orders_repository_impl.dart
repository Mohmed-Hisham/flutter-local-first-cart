import '../../../core/errors/app_exceptions.dart';
import '../../../core/errors/failures.dart';
import '../../../core/result/result.dart';
import '../domain/order.dart';
import '../domain/orders_repository.dart';
import 'orders_local_data_source.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  const OrdersRepositoryImpl(this._local);

  final OrdersLocalDataSource _local;

  @override
  Future<Result<List<Order>>> getOrders() async {
    try {
      return Success(_local.readOrders());
    } on StorageException catch (e) {
      return FailureResult(StorageFailure(e.message));
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> addOrder(Order order) async {
    try {
      await _local.appendOrder(order);
      return const Success(null);
    } on StorageException {
      return const FailureResult(
        StorageFailure('The order could not be saved to your history.'),
      );
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }
}
