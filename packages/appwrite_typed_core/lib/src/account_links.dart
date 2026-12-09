import 'package:appwrite_typed_core/src/team_ids.dart';
import 'package:fpdart/fpdart.dart';

/// The id of an identity.
extension type const IdentityId(String value) implements Object {}

/// The link between an account and the account of the same person at an
/// OAuth provider. The server makes one when the user signs in through the
/// provider. [I] is the type of the account id.
final class AuthIdentity<I> {
  /// Creates an [AuthIdentity].
  const AuthIdentity({
    required this.id,
    required this.userId,
    required this.provider,
    required this.providerUid,
    required this.providerEmail,
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.refreshToken,
    required this.linkedAt,
    required this.updatedAt,
  });

  /// The id of the identity.
  final IdentityId id;

  /// The account the identity belongs to.
  final I userId;

  /// The name of the provider as the server sends it, such as `github`.
  final String provider;

  /// The id of the person at the provider.
  final String providerUid;

  /// The email of the person at the provider, when it gave one.
  final Option<String> providerEmail;

  /// The token to ask the API of the provider with, on behalf of the user,
  /// when the server keeps one.
  final Option<String> accessToken;

  /// When [accessToken] stops working, when the provider said so.
  final Option<DateTime> accessTokenExpiresAt;

  /// The token to get a new [accessToken] with, when the server keeps one.
  final Option<String> refreshToken;

  /// When the account was linked to the provider.
  final DateTime linkedAt;

  /// When the identity last changed: the server refreshes it at every
  /// sign-in through the provider.
  final DateTime updatedAt;

  // The tokens are left out on purpose: this text ends up in logs.
  @override
  String toString() => 'AuthIdentity(id: $id, provider: $provider)';
}

/// A second factor: a way to prove, besides the first sign-in, that the
/// user is who they say.
enum MfaFactor {
  /// A code from an authenticator application.
  totp('totp'),

  /// A code the server sends to the email of the account.
  email('email'),

  /// A code the server sends by SMS to the phone of the account.
  phone('phone'),

  /// One of the recovery codes of the account. Each works once.
  recoveryCode('recoverycode');

  const MfaFactor(this.value);

  /// The name the server gives to this factor.
  final String value;

  /// The factors [factors] says the account can use: the `toMap()` of the
  /// `MfaFactors` of the SDK.
  static Set<MfaFactor> available(Map<String, dynamic> factors) => {
    if (factors['totp'] == true) MfaFactor.totp,
    if (factors['email'] == true) MfaFactor.email,
    if (factors['phone'] == true) MfaFactor.phone,
    if (factors['recoveryCode'] == true) MfaFactor.recoveryCode,
  };
}

/// The place of the signed-in account in a team, or an invitation to it.
final class AuthMembership<I, R> {
  /// Creates an [AuthMembership].
  const AuthMembership({
    required this.id,
    required this.userId,
    required this.teamId,
    required this.teamName,
    required this.roles,
    required this.unknownRoles,
    required this.isOwner,
    required this.isConfirmed,
    required this.invitedAt,
    required this.joinedAt,
  });

  /// The id of the membership.
  final MembershipId id;

  /// The account that is a member.
  final I userId;

  /// The team.
  final TeamId teamId;

  /// The name of the team.
  final String teamName;

  /// The roles of the account in the team that the spec lists.
  final Set<R> roles;

  /// The roles of the account that the spec does not list, as the server
  /// keeps them.
  final Set<String> unknownRoles;

  /// Whether the account has the role `owner` in the team.
  final bool isOwner;

  /// Whether the invitation was accepted. Until then the membership gives
  /// no rights, and the team cannot be read.
  final bool isConfirmed;

  /// When the account was invited.
  final DateTime invitedAt;

  /// When the invitation was accepted, when it was.
  final Option<DateTime> joinedAt;

  @override
  String toString() =>
      'AuthMembership(teamId: $teamId, roles: $roles, '
      'isConfirmed: $isConfirmed)';
}

/// The id of a passkey.
extension type const PasskeyId(String value) implements Object {}

/// A passkey of an account: a key on a device of the user that signs them
/// in without a password.
final class AuthPasskey {
  /// Creates an [AuthPasskey].
  const AuthPasskey({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.lastUsedAt,
  });

  /// The id of the passkey.
  final PasskeyId id;

  /// The name the user or the server gave the passkey.
  final String name;

  /// When the passkey was added.
  final DateTime createdAt;

  /// When the passkey last signed the user in, when it has.
  final Option<DateTime> lastUsedAt;

  @override
  String toString() => 'AuthPasskey(id: $id, name: $name)';
}

/// The code of a second-factor challenge of a user, read on the server: for
/// an application that delivers the code itself. [I] is the type of the
/// account id.
final class MfaChallengeCode<I> {
  /// Creates an [MfaChallengeCode].
  const MfaChallengeCode({
    required this.challengeId,
    required this.userId,
    required this.code,
    required this.expiresAt,
  });

  /// The id of the challenge.
  final String challengeId;

  /// The account the challenge is for.
  final I userId;

  /// The code that completes the challenge.
  final String code;

  /// When the challenge stops working.
  final DateTime expiresAt;

  // The code is left out on purpose: this text ends up in logs.
  @override
  String toString() =>
      'MfaChallengeCode(challengeId: $challengeId, expiresAt: $expiresAt)';
}
