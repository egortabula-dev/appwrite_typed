import 'package:flutter/widgets.dart';
import 'package:orders_app/app/app.dart';
import 'package:orders_app/bootstrap.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = bootstrap();
  runApp(
    App(
      ordersRepository: dependencies.ordersRepository,
      customerId: const String.fromEnvironment('CUSTOMER_ID'),
      managerId: const String.fromEnvironment('MANAGER_ID'),
    ),
  );
}
