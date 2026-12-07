import 'package:flutter/widgets.dart';
import 'package:planner_app/app/app.dart';
import 'package:planner_app/bootstrap.dart';
import 'package:planner_app/login/yandex_token_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = bootstrap();
  runApp(
    App(
      sessionRepository: dependencies.sessionRepository,
      tasksRepository: dependencies.tasksRepository,
      yandexTokenProvider: const MethodChannelYandexTokenProvider(),
    ),
  );
}
