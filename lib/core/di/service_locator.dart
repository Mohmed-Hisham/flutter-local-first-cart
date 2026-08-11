import 'package:get_it/get_it.dart';

import '../storage/local_storage.dart';
import '../../features/cart/data/cart_local_data_source.dart';
import '../../features/cart/data/cart_remote_data_source.dart';
import '../../features/cart/data/cart_repository_impl.dart';
import '../../features/cart/domain/cart_repository.dart';
import '../../features/cart/presentation/cubit/cart_cubit.dart';
import '../../features/cart/presentation/cubit/cart_validation_cubit.dart';
import '../../features/orders/data/orders_local_data_source.dart';
import '../../features/orders/data/orders_repository_impl.dart';
import '../../features/orders/domain/orders_repository.dart';
import '../../features/orders/presentation/cubit/orders_cubit.dart';
import '../../features/products/data/products_remote_data_source.dart';
import '../../features/products/data/products_repository_impl.dart';
import '../../features/products/domain/products_repository.dart';
import '../../features/products/presentation/cubit/products_cubit.dart';
import '../../mock_server/mock_server.dart';

final GetIt getIt = GetIt.instance;

/// Wires the object graph. Registrations only — no logic lives here.
///
/// Repositories are registered against their **interfaces**, so nothing above
/// the data layer can name a concrete implementation. Cubits are factories:
/// each screen gets a fresh instance, except the two that hold state shared
/// across the whole app.
Future<void> configureDependencies({MockServer? server}) async {
  final storage = await HiveLocalStorage.open();
  registerDependencies(storage: storage, server: server ?? MockServer());
}

/// Synchronous half of the wiring, kept separate so tests can supply a fake
/// [LocalStorage] and a fast [MockServer] without opening Hive.
void registerDependencies({
  required LocalStorage storage,
  required MockServer server,
}) {
  getIt
    ..registerSingleton<LocalStorage>(storage)
    ..registerSingleton<MockServer>(server)
    // Data sources
    ..registerLazySingleton(() => ProductsRemoteDataSource(getIt()))
    ..registerLazySingleton(() => CartLocalDataSource(getIt()))
    ..registerLazySingleton(() => CartRemoteDataSource(getIt()))
    ..registerLazySingleton(() => OrdersLocalDataSource(getIt()))
    // Repositories
    ..registerLazySingleton<ProductsRepository>(
      () => ProductsRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<CartRepository>(
      () => CartRepositoryImpl(local: getIt(), remote: getIt()),
    )
    ..registerLazySingleton<OrdersRepository>(
      () => OrdersRepositoryImpl(getIt()),
    )
    // App-wide state: the cart and the order history are shared by several
    // screens and must survive navigation.
    ..registerLazySingleton(() => CartCubit(getIt()))
    ..registerLazySingleton(() => OrdersCubit(getIt()))
    // Screen-scoped state.
    ..registerFactory(() => ProductsCubit(getIt()))
    ..registerFactory(() => CartValidationCubit(getIt()));
}

/// Test helper — drops every registration.
Future<void> resetDependencies() => getIt.reset();
