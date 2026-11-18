import 'package:cabinet_app/app/view/app.dart';
import 'package:cabinet_app/bootstrap.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await bootstrap();
  runApp(App(authRepository: dependencies.authRepository));
}
