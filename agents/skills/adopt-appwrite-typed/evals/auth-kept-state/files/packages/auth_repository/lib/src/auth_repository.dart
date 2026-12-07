import 'dart:async';

import 'package:auth_api_client/auth_api_client.dart';
import 'package:auth_repository/src/failures.dart';
import 'package:auth_repository/src/models/auth_status.dart';
import 'package:auth_repository/src/models/user.dart';
import 'package:auth_repository/src/user_cache.dart';

/// The account of the user. Every method throws an [AuthFailure].
class AuthRepository {
  AuthRepository({
    required this._authApiClient,
    required this._userCache,
  });

  final AuthApiClient _authApiClient;
  final UserCache _userCache;

  final _statuses = StreamController<AuthStatus>.broadcast();
  AuthStatus _current = const AuthStatusUnknown();

  /// The auth status: the current one at once, then every change.
  Stream<AuthStatus> get status => Stream.multi((listener) {
    listener.add(_current);
    final subscription = _statuses.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.onCancel = subscription.cancel;
  });

  /// Finds out who is signed in. The user of the last run is announced at
  /// once, then the answer of the server. Without the network the cached
  /// user stays.
  Future<void> restore() async {
    final cached = await _readCache();
    if (cached != null) _announce(Authenticated(cached, isFromCache: true));
    try {
      final dto = await _authApiClient.getCurrentUser();
      if (dto == null) {
        await _userCache.clear();
        _announce(const Unauthenticated());
      } else {
        await _signedIn(dto);
      }
    } on AuthApiException {
      if (cached == null) _announce(const Unauthenticated());
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) => _guard(
    () async => _signedIn(
      await _authApiClient.signUp(email: email, password: password, name: name),
    ),
  );

  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () async => _signedIn(
          await _authApiClient.signIn(email: email, password: password),
        ),
      );

  Future<void> signOut() => _guard(() async {
    await _authApiClient.signOut();
    await _userCache.clear();
    _announce(const Unauthenticated());
  });

  Future<void> sendPasswordRecovery(String email) =>
      _guard(() => _authApiClient.sendPasswordRecovery(email));

  /// Sets the new password with the `userId` and `secret` of the recovery
  /// link the app was opened with.
  Future<void> confirmPasswordRecovery({
    required Uri link,
    required String newPassword,
  }) => _guard(
    () => _authApiClient.confirmPasswordRecovery(
      userId: link.queryParameters['userId'] ?? '',
      secret: link.queryParameters['secret'] ?? '',
      newPassword: newPassword,
    ),
  );

  Future<void> setTheme(AppTheme theme) => _guard(
    () async => _signedIn(await _authApiClient.updatePrefs(theme: theme.name)),
  );

  Future<void> completeOnboarding() => _guard(
    () async => _signedIn(await _authApiClient.updatePrefs(onboarded: true)),
  );

  Future<void> dispose() => _statuses.close();

  Future<void> _signedIn(UserDto dto) async {
    await _userCache.write(dto.toJson());
    _announce(Authenticated(_toUser(dto)));
  }

  void _announce(AuthStatus status) {
    _current = status;
    _statuses.add(status);
  }

  Future<User?> _readCache() async {
    try {
      final saved = await _userCache.read();
      return saved == null ? null : _toUser(UserDto.fromJson(saved));
    } on Object {
      return null;
    }
  }

  User _toUser(UserDto dto) => User(
    id: dto.id,
    email: dto.email,
    name: dto.name,
    isPremium: dto.isPremium,
    theme: switch (dto.prefs['theme']) {
      'light' => AppTheme.light,
      'dark' => AppTheme.dark,
      _ => AppTheme.system,
    },
    onboarded: dto.prefs['onboarded'] == true,
  );

  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on InvalidCredentialsException {
      throw const InvalidCredentials();
    } on EmailAlreadyUsedException {
      throw const EmailAlreadyInUse();
    } on TooManyRequestsException {
      throw const TooManyAttempts();
    } on AuthApiException catch (error) {
      throw AuthUnknownFailure(error);
    }
  }
}
