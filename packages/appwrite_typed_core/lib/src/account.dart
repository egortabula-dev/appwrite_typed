import 'dart:convert';

import 'package:appwrite_typed_core/src/account_links.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/session.dart';
import 'package:appwrite_typed_core/src/team_ids.dart';
import 'package:appwrite_typed_core/src/unknown_values.dart';
import 'package:fpdart/fpdart.dart';

/// The account of a user of the project.
///
/// [I] is the type of its id, [P] the type of its preferences and [L] the
/// type of its labels.
final class AuthAccount<I, P, L> implements ReportsUnknownValues {
  /// Creates an [AuthAccount].
  const AuthAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.isEmailVerified,
    required this.isPhoneVerified,
    required this.hasMfa,
    required this.isActive,
    required this.labels,
    required this.unknownLabels,
    required this.prefs,
    required this.targets,
    required this.registeredAt,
    this.passwordUpdatedAt = const Option.none(),
    this.accessedAt = const Option.none(),
    this.canImpersonate = false,
  });

  /// The id of the account.
  final I id;

  /// The name, when the account has one.
  final Option<String> name;

  /// The email, when the account has one.
  final Option<String> email;

  /// The phone number, when the account has one.
  final Option<String> phone;

  /// Whether the email is verified.
  final bool isEmailVerified;

  /// Whether the phone number is verified.
  final bool isPhoneVerified;

  /// Whether a second factor is required to sign in.
  final bool hasMfa;

  /// Whether the account is active, as opposed to blocked.
  final bool isActive;

  /// Whether the user may act as other users of the project. Only a key on
  /// the server can allow it.
  final bool canImpersonate;

  /// The labels of the account that the spec knows.
  final Set<L> labels;

  /// The labels of the account that the spec does not list.
  final Set<String> unknownLabels;

  /// The preferences of the account.
  final P prefs;

  /// The targets of the account: its email, its phone number and the
  /// devices registered for push notifications. Any of them can be
  /// subscribed to a messaging topic.
  final List<AuthTarget<I>> targets;

  /// The [targets] that are the email of the account.
  List<AuthEmailTarget<I>> get emailTargets =>
      targets.whereType<AuthEmailTarget<I>>().toList();

  /// The [targets] that are the phone number of the account.
  List<AuthSmsTarget<I>> get smsTargets =>
      targets.whereType<AuthSmsTarget<I>>().toList();

  /// The [targets] that are devices registered for push notifications.
  List<AuthPushTarget<I>> get pushTargets =>
      targets.whereType<AuthPushTarget<I>>().toList();

  /// When the account was created.
  final DateTime registeredAt;

  /// When the password was last set, or `None` when the account has never
  /// had one.
  ///
  /// A user invited to a team by email, or one who only signs in with a
  /// magic link, an OTP or OAuth2, has no password: this tells such an
  /// account from one a person has signed up with.
  final Option<DateTime> passwordUpdatedAt;

  /// When the user was last active, or `None` when the server has not
  /// recorded it. The server updates it at most once a day.
  final Option<DateTime> accessedAt;

  /// The values of enum preferences that this build does not know.
  ///
  /// The labels in [unknownLabels] are not among them: the spec lists the
  /// labels the application needs, and the server may have others for its
  /// own use.
  @override
  Iterable<UnknownEnumValue> get unknownValues => switch (prefs) {
    final ReportsUnknownValues prefs => prefs.unknownValues,
    _ => const [],
  };

  @override
  String toString() => 'AuthAccount(id: $id, name: $name, email: $email)';
}

/// The id of a target of an account: an address the server can send the
/// messages of the account to.
extension type const TargetId(String value) implements Object {}

/// The id of a push target. It is a [TargetId]: whatever takes a target of
/// any kind takes it.
extension type const PushTargetId(String value) implements TargetId {}

/// A target of an account: an address the server can send its messages to,
/// and what a messaging topic is subscribed with. [I] is the type of the
/// account id.
///
/// What it is an address of is its type: [AuthEmailTarget], [AuthSmsTarget],
/// [AuthPushTarget], or [AuthOtherTarget] for a kind a newer server adds.
sealed class AuthTarget<I> {
  const AuthTarget({
    required this.userId,
    required this.providerId,
    required this.isExpired,
    required this.registeredAt,
  });

  /// The id of the target.
  TargetId get id;

  /// The account the target belongs to.
  final I userId;

  /// The messaging provider of the project the target is bound to, when it
  /// is bound to one.
  final Option<String> providerId;

  /// Whether messages no longer reach the address, as a push service says
  /// of a token it has refused.
  final bool isExpired;

  /// When the target was made.
  final DateTime registeredAt;
}

/// The email of the account as a target. The server makes it itself when
/// the account gets an email.
final class AuthEmailTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthEmailTarget].
  const AuthEmailTarget({
    required this.id,
    required this.email,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// The address messages go to.
  final String email;

  @override
  String toString() => 'AuthEmailTarget(id: $id)';
}

/// The phone number of the account as a target. The server makes it itself
/// when the account gets a phone number.
final class AuthSmsTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthSmsTarget].
  const AuthSmsTarget({
    required this.id,
    required this.phone,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// The number messages go to.
  final String phone;

  @override
  String toString() => 'AuthSmsTarget(id: $id)';
}

/// A device the server can send push notifications of the account to: the
/// token the push service of the device gave the application, registered
/// with the account.
final class AuthPushTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthPushTarget].
  const AuthPushTarget({
    required this.id,
    required this.token,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final PushTargetId id;

  /// The token of the device at its push service: FCM or APNs.
  final String token;

  @override
  String toString() => 'AuthPushTarget(id: $id, isExpired: $isExpired)';
}

/// A target of a kind this version of the package does not know: a server
/// newer than it has it.
final class AuthOtherTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthOtherTarget].
  const AuthOtherTarget({
    required this.id,
    required this.kind,
    required this.address,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// What the server calls the kind.
  final String kind;

  /// The address as the server holds it.
  final String address;

  @override
  String toString() => 'AuthOtherTarget(id: $id, kind: $kind)';
}

/// Reads accounts and their targets from what the server sent, as a map:
/// the `toMap()` of a `User` or a `Target` of either SDK. [I] is the type
/// of the account id, [P] of its preferences and [L] of its labels.
final class AccountReader<I, P, L> {
  /// Creates an [AccountReader] that types the id with [toId], the
  /// preferences with [toPrefs] and a label with [toLabel]: `None` for a
  /// label the spec does not list.
  const AccountReader({
    required this.toId,
    required this.toPrefs,
    required this.toLabel,
  });

  /// The typed id of the account with the id [id].
  final I Function(String id) toId;

  /// The typed preferences of the account from their map.
  final P Function(Map<String, dynamic> prefs) toPrefs;

  /// The typed label stored as [label], when the spec lists it.
  final Option<L> Function(String label) toLabel;

  /// The account in [user], the `toMap()` of a `User`. A value that does
  /// not decode is a [MappingFailure].
  Either<MappingFailure, AuthAccount<I, P, L>> account(
    Map<String, dynamic> user,
  ) => Either.tryCatch(
    () {
      final labels = [
        for (final label in user['labels'] as List<dynamic>)
          (label as String, toLabel(label)),
      ];
      return AuthAccount(
        id: toId(user[r'$id'] as String),
        name: _present(user['name']),
        email: _present(user['email']),
        phone: _present(user['phone']),
        isEmailVerified: user['emailVerification'] as bool,
        isPhoneVerified: user['phoneVerification'] as bool,
        hasMfa: user['mfa'] as bool,
        isActive: user['status'] as bool,
        labels: {
          for (final (_, known) in labels)
            if (known case Some(:final value)) value,
        },
        unknownLabels: {
          for (final (label, known) in labels)
            if (known.isNone()) label,
        },
        prefs: toPrefs(_prefsOf(user['prefs'])),
        targets: List.unmodifiable([
          for (final target in user['targets'] as List<dynamic>? ?? const [])
            this.target(Map<String, dynamic>.from(target as Map)),
        ]),
        registeredAt: DateTime.parse(user['registration'] as String),
        passwordUpdatedAt: _dateOf(user['passwordUpdate']),
        accessedAt: _dateOf(user['accessedAt']),
        canImpersonate: user['impersonator'] as bool? ?? false,
      );
    },
    (error, stackTrace) => MappingFailure(
      itemId: '${user[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// [target], the `toMap()` of a `Target`, as what it is an address of.
  /// Throws when a value does not decode.
  AuthTarget<I> target(Map<String, dynamic> target) {
    final id = target[r'$id'] as String;
    final address = target['identifier'] as String;
    final userId = toId(target['userId'] as String);
    final providerId = _present(target['providerId']);
    final isExpired = target['expired'] as bool? ?? false;
    final registeredAt = DateTime.parse(target[r'$createdAt'] as String);
    return switch (target['providerType'] as String) {
      'email' => AuthEmailTarget(
        id: TargetId(id),
        email: address,
        userId: userId,
        providerId: providerId,
        isExpired: isExpired,
        registeredAt: registeredAt,
      ),
      'sms' => AuthSmsTarget(
        id: TargetId(id),
        phone: address,
        userId: userId,
        providerId: providerId,
        isExpired: isExpired,
        registeredAt: registeredAt,
      ),
      'push' => AuthPushTarget(
        id: PushTargetId(id),
        token: address,
        userId: userId,
        providerId: providerId,
        isExpired: isExpired,
        registeredAt: registeredAt,
      ),
      final kind => AuthOtherTarget(
        id: TargetId(id),
        kind: kind,
        address: address,
        userId: userId,
        providerId: providerId,
        isExpired: isExpired,
        registeredAt: registeredAt,
      ),
    };
  }

  /// Reads the session [session] gives, the `toMap()` of a `Session` of the
  /// SDK. [toBrowser] finds the browser of the SDK by its code.
  Either<MappingFailure, AccountSession<I, B>> session<B>(
    Map<String, dynamic> session, {
    required Option<B> Function(String code) toBrowser,
  }) => Either.tryCatch(
    () {
      final provider = session['provider'] as String;
      return AccountSession(
        id: SessionId(session[r'$id'] as String),
        userId: toId(session['userId'] as String),
        kind: SessionKind.values.firstWhere(
          (kind) => kind.value == provider,
          orElse: () => SessionKind.other,
        ),
        provider: provider,
        isCurrent: session['current'] as bool,
        createdAt: DateTime.parse(session[r'$createdAt'] as String),
        expiresAt: DateTime.parse(session['expire'] as String),
        factors: {
          for (final factor in session['factors'] as List<dynamic>)
            factor as String,
        },
        clientName: _present(session['clientName']),
        osName: _present(session['osName']),
        deviceName: _present(session['deviceName']),
        countryCode: CountryCode.parse(session['countryCode'] as String),
        browser: _present(session['clientCode'])
            .filter((_) => session['clientType'] == 'browser')
            .flatMap((code) => toBrowser(code.toLowerCase())),
        ip: session['ip'] as String,
        secret: _present(session['secret']),
        userName: _present(session['userName']),
      );
    },
    (error, stackTrace) => MappingFailure(
      itemId: '${session[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// Reads the device of account switching [device] gives, the `toMap()` of
  /// a `Device` of the SDK, with its sessions.
  Either<MappingFailure, AccountDevice<I, B>> device<B>(
    Map<String, dynamic> device, {
    required Option<B> Function(String code) toBrowser,
  }) =>
      Either.tryCatch(
        () => (
          id: DeviceId(device[r'$id'] as String),
          createdAt: DateTime.parse(device[r'$createdAt'] as String),
          expiresAt: DateTime.parse(device['expire'] as String),
          activeSessionId: _present(
            device['activeSessionId'],
          ).map(SessionId.new),
        ),
        (error, stackTrace) => MappingFailure(
          itemId: '${device[r'$id']}',
          error: error,
          stackTrace: stackTrace,
        ),
      ).flatMap(
        (head) =>
            [
                  for (final session
                      in device['sessions'] as List<dynamic>? ?? const [])
                    (session as Map).cast<String, dynamic>(),
                ]
                .traverseEither(
                  (session) => this.session(session, toBrowser: toBrowser),
                )
                .map(
                  (sessions) => AccountDevice(
                    id: head.id,
                    createdAt: head.createdAt,
                    expiresAt: head.expiresAt,
                    activeSessionId: head.activeSessionId,
                    sessions: sessions,
                  ),
                ),
      );

  /// Reads who the JWT [jwt] speaks for and until when, out of its middle
  /// part.
  Either<MappingFailure, AuthJwt<I>> jwt(String jwt) => Either.tryCatch(
    () => switch (jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(jwt.split('.')[1]))),
    )) {
      {
        'userId': final String userId,
        'sessionId': final String sessionId,
        'exp': final int expiry,
      } =>
        AuthJwt(
          value: jwt,
          userId: toId(userId),
          sessionId: SessionId(sessionId),
          expiresAt: DateTime.fromMillisecondsSinceEpoch(
            expiry * 1000,
            isUtc: true,
          ),
        ),
      _ => throw const FormatException(
        'The JWT lacks userId, sessionId or exp',
      ),
    },
    (error, stackTrace) =>
        MappingFailure(itemId: '', error: error, stackTrace: stackTrace),
  );

  /// Reads the token [token] gives, the `toMap()` of a `Token` of the SDK.
  Either<MappingFailure, AuthToken<I>> token(Map<String, dynamic> token) =>
      Either.tryCatch(
        () => AuthToken(
          tokenId: token[r'$id'] as String,
          userId: toId(token['userId'] as String),
          secret: token['secret'] as String,
          createdAt: DateTime.parse(token[r'$createdAt'] as String),
          expiresAt: DateTime.parse(token['expire'] as String),
          phrase: _present(token['phrase']),
        ),
        (error, stackTrace) => MappingFailure(
          itemId: '${token[r'$id']}',
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// Reads the identity [identity] gives, the `toMap()` of an `Identity` of
  /// the SDK.
  Either<MappingFailure, AuthIdentity<I>> identity(
    Map<String, dynamic> identity,
  ) => Either.tryCatch(
    () => AuthIdentity(
      id: IdentityId(identity[r'$id'] as String),
      userId: toId(identity['userId'] as String),
      provider: identity['provider'] as String,
      providerUid: identity['providerUid'] as String,
      providerEmail: _present(identity['providerEmail']),
      accessToken: _present(identity['providerAccessToken']),
      accessTokenExpiresAt: _present(
        identity['providerAccessTokenExpiry'],
      ).flatMap((text) => Option.fromNullable(DateTime.tryParse(text))),
      refreshToken: _present(identity['providerRefreshToken']),
      linkedAt: DateTime.parse(identity[r'$createdAt'] as String),
      updatedAt: DateTime.parse(identity[r'$updatedAt'] as String),
    ),
    (error, stackTrace) => _failure(identity, error, stackTrace),
  );

  /// Reads the membership [membership] gives, the `toMap()` of a
  /// `Membership` of the SDK. [toRole] finds a role the application knows;
  /// the others go to [AuthMembership.unknownRoles].
  Either<MappingFailure, AuthMembership<I, R>> membership<R>(
    Map<String, dynamic> membership, {
    required Option<R> Function(String role) toRole,
  }) => Either.tryCatch(() {
    final raw = [
      for (final role in membership['roles'] as List<dynamic>) role as String,
    ];
    final roles = [for (final role in raw) (role, toRole(role))];
    return AuthMembership(
      id: MembershipId(membership[r'$id'] as String),
      userId: toId(membership['userId'] as String),
      teamId: TeamId(membership['teamId'] as String),
      teamName: membership['teamName'] as String,
      roles: {
        for (final (_, known) in roles)
          if (known case Some(:final value)) value,
      },
      unknownRoles: {
        for (final (role, known) in roles)
          if (known.isNone()) role,
      },
      isOwner: raw.contains('owner'),
      isConfirmed: membership['confirm'] as bool,
      invitedAt: DateTime.parse(membership['invited'] as String),
      joinedAt: _present(
        membership['joined'],
      ).flatMap((text) => Option.fromNullable(DateTime.tryParse(text))),
    );
  }, (error, stackTrace) => _failure(membership, error, stackTrace));

  /// Reads the passkey [passkey] gives, the `toMap()` of a `Passkey` of the
  /// SDK.
  Either<MappingFailure, AuthPasskey> passkey(Map<String, dynamic> passkey) =>
      Either.tryCatch(
        () => AuthPasskey(
          id: PasskeyId(passkey[r'$id'] as String),
          name: passkey['name'] as String,
          createdAt: DateTime.parse(passkey[r'$createdAt'] as String),
          lastUsedAt: _present(
            passkey['accessedAt'],
          ).flatMap((text) => Option.fromNullable(DateTime.tryParse(text))),
        ),
        (error, stackTrace) => _failure(passkey, error, stackTrace),
      );

  /// Reads the code of a challenge [challenge] gives, the `toMap()` of an
  /// `MfaChallengeSecret` of the SDK.
  Either<MappingFailure, MfaChallengeCode<I>> mfaCode(
    Map<String, dynamic> challenge,
  ) => Either.tryCatch(
    () => MfaChallengeCode(
      challengeId: challenge[r'$id'] as String,
      userId: toId(challenge['userId'] as String),
      code: challenge['code'] as String,
      expiresAt: DateTime.parse(challenge['expire'] as String),
    ),
    (error, stackTrace) => _failure(challenge, error, stackTrace),
  );

  static MappingFailure _failure(
    Map<String, dynamic> item,
    Object error,
    StackTrace stackTrace,
  ) => MappingFailure(
    itemId: '${item[r'$id']}',
    error: error,
    stackTrace: stackTrace,
  );
}

/// The preferences in `Preferences.toMap()` of the SDK, which wraps them in
/// `data`.
Map<String, dynamic> _prefsOf(Object? prefs) => switch (prefs) {
  {'data': final Map<dynamic, dynamic> data} => Map<String, dynamic>.from(data),
  _ => const {},
};

/// The server sends an empty string for what is not set.
/// The time in [value], or `None` for an empty string: the server writes
/// one for a time that has not come yet.
Option<DateTime> _dateOf(Object? value) => _present(
  value,
).flatMap((text) => Option.fromNullable(DateTime.tryParse(text)));

Option<String> _present(Object? value) => switch (value) {
  final String value when value.isNotEmpty => Option.of(value),
  _ => const Option.none(),
};
