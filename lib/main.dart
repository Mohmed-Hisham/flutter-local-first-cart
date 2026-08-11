import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Storage must be open before the object graph is built: repositories are
  // constructed with it, and the cart is restored on the first frame.
  await configureDependencies();
  runApp(const LocalFirstCartApp());
}
