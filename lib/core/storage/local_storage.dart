import 'package:hive_flutter/hive_flutter.dart';

import '../errors/app_exceptions.dart';

/// A minimal key/value abstraction over Hive.
///
/// It exists so the data layer depends on an interface rather than on Hive
/// directly, which keeps tests free of a real box (see `FakeLocalStorage` in
/// the test suite) and would make swapping the storage engine a one-file
/// change.
abstract interface class LocalStorage {
  Object? read(String key);

  Future<void> write(String key, Object? value);

  Future<void> delete(String key);
}

class HiveLocalStorage implements LocalStorage {
  const HiveLocalStorage(this._box);

  static const String boxName = 'local_first_cart';

  final Box<dynamic> _box;

  /// Opens the app's single box. Must be awaited before the DI graph is
  /// built, since the storage instance is a dependency of the repositories.
  static Future<HiveLocalStorage> open() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<dynamic>(boxName);
    return HiveLocalStorage(box);
  }

  @override
  Object? read(String key) {
    try {
      return _box.get(key);
    } catch (e) {
      throw StorageException('Failed to read "$key": $e');
    }
  }

  @override
  Future<void> write(String key, Object? value) async {
    try {
      await _box.put(key, value);
    } catch (e) {
      throw StorageException('Failed to write "$key": $e');
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _box.delete(key);
    } catch (e) {
      throw StorageException('Failed to delete "$key": $e');
    }
  }
}
