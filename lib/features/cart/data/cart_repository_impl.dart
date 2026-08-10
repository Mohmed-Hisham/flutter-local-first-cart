import '../../../core/errors/app_exceptions.dart';
import '../../../core/errors/failures.dart';
import '../../../core/result/result.dart';
import '../domain/cart.dart';
import '../domain/cart_repository.dart';
import '../domain/cart_validation.dart';
import 'cart_local_data_source.dart';
import 'cart_remote_data_source.dart';

/// The single catch boundary for the cart feature.
///
/// Local operations only touch storage; remote operations only touch the
/// server. Nothing here mutates the cart — reconciliation is a domain
/// decision the cubit invokes deliberately.
class CartRepositoryImpl implements CartRepository {
  const CartRepositoryImpl({
    required CartLocalDataSource local,
    required CartRemoteDataSource remote,
  }) : _local = local,
       _remote = remote;

  final CartLocalDataSource _local;
  final CartRemoteDataSource _remote;

  @override
  Future<Result<Cart>> load() async {
    try {
      return Success(_local.readCart());
    } on StorageException catch (e) {
      return FailureResult(StorageFailure(e.message));
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> save(Cart cart) async {
    try {
      await _local.writeCart(cart);
      return const Success(null);
    } on StorageException {
      return const FailureResult(
        StorageFailure('Your cart could not be saved on this device.'),
      );
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> clear() async {
    try {
      await _local.clearCart();
      return const Success(null);
    } on StorageException {
      return const FailureResult(
        StorageFailure('Your cart could not be cleared on this device.'),
      );
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }

  @override
  Future<Result<CartValidation>> validate(Cart cart) async {
    try {
      final dto = await _remote.validate(cart);
      return Success(dto.toEntity(cart));
    } on NetworkException {
      return const FailureResult(
        NetworkFailure(
          'Could not validate your cart. Your cart is saved on this device.',
        ),
      );
    } on BadRequestException catch (e) {
      return FailureResult(ValidationFailure(e.message));
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }

  @override
  Future<Result<OrderPlacement>> placeOrder(Cart cart) async {
    try {
      final dto = await _remote.placeOrder(cart);
      if (dto.accepted && dto.orderId != null) {
        return Success(OrderAccepted(dto.orderId!));
      }
      final validation = dto.validation?.toEntity(cart);
      if (validation == null) {
        return const FailureResult(
          UnexpectedFailure('The order was rejected for an unknown reason.'),
        );
      }
      return Success(OrderRejected(validation));
    } on NetworkException {
      return const FailureResult(
        NetworkFailure(
          'Could not place your order. Your cart is saved on this device.',
        ),
      );
    } on BadRequestException catch (e) {
      return FailureResult(ValidationFailure(e.message));
    } catch (_) {
      return const FailureResult(UnexpectedFailure());
    }
  }
}
