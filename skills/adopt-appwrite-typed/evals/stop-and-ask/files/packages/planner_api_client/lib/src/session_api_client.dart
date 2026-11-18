import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:planner_api_client/src/exceptions.dart';
import 'package:planner_api_client/src/models/member_dto.dart';

/// Signs the user in and out.
class SessionApiClient {
  const SessionApiClient({required this._account, required this._functions});

  /// Our function that checks a Yandex token and issues a one-time secret.
  static const _signInFunctionId = 'yandex-sign-in';

  final Account _account;
  final Functions _functions;

  /// Signs in with an OAuth token of Yandex.
  ///
  /// Appwrite does not accept Yandex tokens, so the token goes to the
  /// function, and the user id and secret it answers with are exchanged for
  /// a session.
  Future<MemberDto> signInWithYandex(String yandexToken) => _guard(() async {
    final execution = await _functions.createExecution(
      functionId: _signInFunctionId,
      body: jsonEncode({'token': yandexToken}),
    );
    if (execution.responseStatusCode != 200) {
      throw YandexSignInRefusedException(
        execution.responseStatusCode,
        execution.responseBody,
      );
    }
    final answer = jsonDecode(execution.responseBody) as Map<String, dynamic>;
    await _account.createSession(
      userId: answer['userId'] as String,
      secret: answer['secret'] as String,
    );
    return MemberDto.fromUser(await _account.get());
  });

  /// The signed-in member, or `null` when nobody is signed in.
  Future<MemberDto?> getCurrentMember() async {
    try {
      return await _guard(
        () async => MemberDto.fromUser(await _account.get()),
      );
    } on ForbiddenException {
      return null;
    }
  }

  Future<void> signOut() => _guard(() async {
    await _account.deleteSession(sessionId: 'current');
  });

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PlannerApiException {
      rethrow;
    } on AppwriteException catch (error) {
      throw switch (error.code) {
        401 || 403 => const ForbiddenException(),
        _ => RequestException(error, code: error.code),
      };
    } on Object catch (error) {
      throw RequestException(error);
    }
  }
}
