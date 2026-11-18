import 'package:appwrite/appwrite.dart';
import 'package:auth_api_client/src/exceptions.dart';
import 'package:auth_api_client/src/user_dto.dart';

/// Talks to the account of the user.
class AuthApiClient {
  const AuthApiClient({
    required this._account,
    required this._recoveryUrl,
  });

  final Account _account;

  /// Where the link of the recovery email leads.
  final String _recoveryUrl;

  /// Creates an account and signs in to it.
  Future<UserDto> signUp({
    required String email,
    required String password,
    String? name,
  }) => _guard(() async {
    await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: name,
    );
    await _account.createEmailPasswordSession(
      email: email,
      password: password,
    );
    return UserDto.fromUser(await _account.get());
  });

  Future<UserDto> signIn({
    required String email,
    required String password,
  }) => _guard(() async {
    await _account.createEmailPasswordSession(
      email: email,
      password: password,
    );
    return UserDto.fromUser(await _account.get());
  });

  Future<void> signOut() => _guard(() async {
    await _account.deleteSession(sessionId: 'current');
  });

  /// The signed-in user, or `null` when nobody is signed in.
  Future<UserDto?> getCurrentUser() async {
    try {
      return await _guard(() async => UserDto.fromUser(await _account.get()));
    } on NotSignedInException {
      return null;
    }
  }

  /// Sends the email with the link that lets the user set a new password.
  Future<void> sendPasswordRecovery(String email) => _guard(() async {
    await _account.createRecovery(email: email, url: _recoveryUrl);
  });

  /// Sets the new password with what the link of the email carried.
  Future<void> confirmPasswordRecovery({
    required String userId,
    required String secret,
    required String newPassword,
  }) => _guard(() async {
    await _account.updateRecovery(
      userId: userId,
      secret: secret,
      password: newPassword,
    );
  });

  /// Changes the given preferences and keeps the others: the server replaces
  /// the whole object, so the current one is read first.
  Future<UserDto> updatePrefs({String? theme, bool? onboarded}) => _guard(
    () async {
      final current = await _account.getPrefs();
      final user = await _account.updatePrefs(
        prefs: {
          ...current.data,
          'theme': ?theme,
          'onboarded': ?onboarded,
        },
      );
      return UserDto.fromUser(user);
    },
  );

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on AppwriteException catch (error) {
      throw switch (error) {
        AppwriteException(type: 'user_invalid_credentials') =>
          const InvalidCredentialsException(),
        AppwriteException(code: 401) => const NotSignedInException(),
        AppwriteException(code: 409) => const EmailAlreadyUsedException(),
        AppwriteException(code: 429) => const TooManyRequestsException(),
        _ => AuthRequestException(error, code: error.code),
      };
    } on Object catch (error) {
      throw AuthRequestException(error);
    }
  }
}
