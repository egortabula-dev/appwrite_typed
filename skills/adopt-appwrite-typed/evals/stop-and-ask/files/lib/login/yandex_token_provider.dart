import 'package:flutter/services.dart';

/// Gets an OAuth token of the user from Yandex.
// The interface is implemented below over a method channel.
// ignore: one_member_abstracts
abstract interface class YandexTokenProvider {
  /// The token, or `null` when the user closed the login sheet.
  Future<String?> getToken();
}

/// Asks the native shell, which shows the login sheet of the Yandex Login
/// SDK. The id of the Yandex OAuth application lives in the native projects.
class MethodChannelYandexTokenProvider implements YandexTokenProvider {
  const MethodChannelYandexTokenProvider();

  static const _channel = MethodChannel('planner/yandex');

  @override
  Future<String?> getToken() => _channel.invokeMethod<String>('login');
}
