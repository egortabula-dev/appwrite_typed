import 'dart:convert';

import 'package:auth_client/auth_client.dart';
import 'package:fpdart/fpdart.dart';

/// Keeps the code the user was asked for, so that the code screen survives a
/// restart of the app.
abstract interface class PendingCodeStore {
  Future<String?> read();
  Future<void> write(String? value);
}

/// Why the authenticator could not be removed, as the screen shows it.
enum RemoveAuthenticatorFailure { offline, confirmAgain, signedOut, other }

class AuthRepository {
  AuthRepository({required this.client, required this.pending});

  final AuthClient client;
  final PendingCodeStore pending;

  /// Keeps [challenge] until the user typed the code.
  Future<void> remember(EmailSignInChallenge<AuthUserId> challenge) =>
      pending.write(
        jsonEncode({
          'userId': challenge.userId.value,
          'expiresAt': challenge.expiresAt.toIso8601String(),
        }),
      );

  /// The challenge kept by [remember], also after a restart.
  Future<Option<EmailSignInChallenge<AuthUserId>>> pendingChallenge() async {
    final text = await pending.read();
    if (text == null) return const None();
    final json = jsonDecode(text) as Map<String, dynamic>;
    return Some(
      EmailSignInChallenge(
        userId: AuthUserId(json['userId'] as String),
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        phrase: const None(),
      ),
    );
  }

  /// Signs in with what our own server answered: `{"userId", "secret"}`.
  TaskEither<SignInException, AuthUser> signInWithPartner(
    Map<String, dynamic> answer,
  ) => client.signInWithCustomToken(
    userId: AuthUserId(answer['userId'] as String),
    secret: answer['secret'] as String,
  );

  /// Turns the second factor off: removes the authenticator, then the demand.
  TaskEither<RemoveAuthenticatorFailure, Unit> removeAuthenticator() => client
      .removeMfaAuthenticator()
      .mapLeft(
        (failure) => switch (failure) {
          MfaAuthenticatorNoConnection() ||
          MfaAuthenticatorTimedOut() => RemoveAuthenticatorFailure.offline,
          MfaAuthenticatorChallengeRequired() ||
          MfaAuthenticatorMfaRequired() =>
            RemoveAuthenticatorFailure.confirmAgain,
          MfaAuthenticatorNotSignedIn() => RemoveAuthenticatorFailure.signedOut,
          MfaAuthenticatorInvalidCode() ||
          MfaAuthenticatorNotFound() ||
          MfaAuthenticatorRateLimited() ||
          MfaAuthenticatorRejected() ||
          MfaAuthenticatorServerError() ||
          MfaAuthenticatorUnexpected() => RemoveAuthenticatorFailure.other,
        },
      )
      .flatMap(
        (_) => client
            .disableMfa()
            .mapLeft((_) => RemoveAuthenticatorFailure.other)
            .map((_) => unit),
      );
}
