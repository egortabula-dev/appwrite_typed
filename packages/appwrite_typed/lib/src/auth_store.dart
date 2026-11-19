import 'package:fpdart/fpdart.dart';

/// Where the client keeps the account of the signed-in user between the
/// launches of the application, so that the next launch can show it before
/// the server answers, and when there is no connection at all.
///
/// The application implements it over the storage it already uses. What is
/// kept is one string: the account as the server described it. It holds the
/// name, the email, the phone, the labels, the preferences and the targets
/// of the account, which are its email, its phone and the tokens its devices
/// have at their push services. It holds no session and nothing that signs
/// in: those the SDK keeps itself. It is personal data, so a storage the
/// system encrypts is the better place.
///
/// The client swallows whatever these methods throw: a broken storage costs
/// the cached account and nothing else.
abstract interface class AuthStore {
  /// The kept account, or none when nothing is kept.
  Future<Option<String>> read();

  /// Keeps [account] in place of what was kept before.
  Future<void> write(String account);

  /// Forgets the kept account.
  Future<void> clear();
}

/// An [AuthStore] that keeps the account in memory: for tests, and for
/// trying the cache out. It forgets everything when the process ends.
final class InMemoryAuthStore implements AuthStore {
  /// Creates an [InMemoryAuthStore], with [kept] in it when given.
  InMemoryAuthStore([this.kept = const Option.none()]);

  /// What is kept now.
  Option<String> kept;

  @override
  Future<Option<String>> read() async => kept;

  @override
  Future<void> write(String account) async => kept = Some(account);

  @override
  Future<void> clear() async => kept = const Option.none();
}
