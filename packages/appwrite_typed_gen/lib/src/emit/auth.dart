import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/emit/models.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _fpdart = 'package:fpdart/fpdart.dart';
const _mappable = 'package:dart_mappable/dart_mappable.dart';

/// The `auth` section of a package translated to Dart.
class AuthIR {
  /// Translates [spec].
  const AuthIR(this.spec);

  /// The `auth` section of the spec.
  final AuthSpec spec;

  /// Whether the account has typed labels.
  bool get hasLabels => spec.labels.isNotEmpty;

  /// Whether the account has typed preferences.
  bool get hasPrefs => spec.prefs.isNotEmpty;

  /// The type of the preferences: the generated class, or `Unit` when the
  /// spec declares none.
  String get prefsType => hasPrefs ? 'AuthPrefs' : 'Unit';

  /// The type of a label: the generated enum, or `Never` when the spec
  /// declares none.
  String get labelType => hasLabels ? 'AuthLabel' : 'Never';

  /// The name of the enum of the values of [pref].
  String enumOf(PrefSpec pref) => 'Auth${pascal(pref.name)}';

  /// The names of the methods of the client.
  List<String> get methods => [
    'restore',
    if (_has('emailPassword')) ...[
      'signUp',
      'signInWithEmailPassword',
      'updateEmail',
      'updatePassword',
    ],
    if (_has('emailOtp')) ...['sendSignInCode', 'signInWithEmailCode'],
    if (_has('phoneOtp')) ...['sendPhoneSignInCode', 'signInWithPhoneCode'],
    if (_has('magicUrl')) ...['sendMagicLink', 'signInWithMagicLink'],
    if (_has('anonymous')) 'signInAnonymously',
    if (_has('oauthBrowser')) 'signInWithOAuth',
    if (_native('google')) 'signInWithGoogle',
    if (_native('apple')) 'signInWithApple',
    for (final provider in spec.functionProviders.keys)
      'signInWith${pascal(provider)}',
    if (_has('customToken')) 'signInWithCustomToken',
    'signOut',
    'signOutEverywhere',
    'signOutOtherSessions',
    'endSession',
    'getSessions',
    'getSession',
    'refreshSession',
    'deactivateAccount',
    'getPhoto',
    'photoUrl',
    'updateName',
    if (hasPrefs) 'updatePrefs',
    if (_offers('emailVerification')) ...[
      'sendEmailVerificationCode',
      'confirmEmailVerificationCode',
      'sendEmailVerificationLink',
      'confirmEmailVerification',
    ],
    if (_offers('phoneVerification')) ...[
      'updatePhone',
      'sendPhoneVerificationCode',
      'confirmPhoneVerificationCode',
    ],
    if (_offers('passwordRecovery')) ...[
      'sendRecoveryCode',
      'confirmRecoveryCode',
      'sendRecoveryLink',
      'confirmRecovery',
    ],
    if (_offers('mfa')) ...[
      'getMfaFactors',
      'startMfaChallenge',
      'confirmMfaChallenge',
      'enableMfa',
      'disableMfa',
      'addMfaAuthenticator',
      'confirmMfaAuthenticator',
      'removeMfaAuthenticator',
      'createMfaRecoveryCodes',
      'getMfaRecoveryCodes',
      'regenerateMfaRecoveryCodes',
    ],
    if (_offers('identities')) ...['getIdentities', 'removeIdentity'],
    if (_offers('jwt')) 'createJwt',
    if (_offers('push')) ...[
      'registerPushTarget',
      'updatePushTarget',
      'removePushTarget',
    ],
    if (_offers('memberships')) 'getMemberships',
    if (_offers('watch')) 'watchAccount',
    'close',
  ];

  bool _offers(String feature) => spec.features.contains(feature);

  bool _has(String method) => spec.methods.contains(method);

  bool _native(String provider) => spec.nativeProviders.contains(provider);

  /// The lines of the comment of `signInWithOAuth` that send the reader to
  /// the native sign-in.
  String get _nativeHint => switch ([
    if (_native('google')) '[signInWithGoogle]',
    if (_native('apple')) '[signInWithApple]',
    for (final provider in spec.functionProviders.keys)
      '[signInWith${pascal(provider)}]',
  ]) {
    [] =>
      '  /// This is the sign-in through the browser. The native sign-in, with\n'
          '  /// the system sheet of the provider and without a browser, exists\n'
          '  /// for Google and Apple: list them under `oauthNative` in the spec.',
    final methods =>
      '  /// This is the sign-in through the browser. For the native sign-in,\n'
          '  /// with the system sheet of the provider and without a browser,\n'
          '  /// use:\n'
          '  ///\n'
          '${methods.map((method) => '  /// - $method').join('\n')}',
  };

  /// The lines of the comment of a native sign-in that send the reader to
  /// the sign-in through the browser.
  String get _browserHint => _has('oauthBrowser')
      ? '  /// This is the native sign-in. For the sign-in through the browser\n'
            '  /// use [signInWithOAuth].'
      : '  /// This is the native sign-in. For the sign-in through the browser\n'
            '  /// list the provider under `oauthBrowser` in the spec.';

  String _typeOf(PrefSpec pref) => switch (pref.type) {
    'string' => 'String',
    'int' => 'int',
    'double' => 'double',
    'bool' => 'bool',
    // Read and written as one: the preferences go back to the server whole,
    // so a value this build does not know has to survive the way.
    _ => 'EnumValue<${enumOf(pref)}>',
  };

  String _defaultOf(PrefSpec pref) => switch (pref.defaultValue) {
    final String value when pref.type == 'enum' =>
      'const KnownValue(${enumOf(pref)}.'
          '${enumConstants(pref.values)[value] ?? enumConstant(value)})',
    final String value => literal(value),
    final num value when pref.type == 'double' => '${value.toDouble()}',
    final Object value => '$value',
    null => 'const Option.none()',
  };

  /// The generated files, path to source.
  Map<String, String> emit(String package) => {
    'lib/src/models/auth_user_id.dart': '''
/// The id of an account.
extension type const AuthUserId(String value) implements Object {}
''',
    if (hasLabels) 'lib/src/models/auth_label.dart': _emitLabels(),
    if (_has('oauthBrowser'))
      'lib/src/models/auth_oauth_provider.dart': _emitProviders(),
    for (final pref in spec.prefs)
      if (pref.type == 'enum')
        'lib/src/models/${snake(enumOf(pref))}.dart': _emitEnum(pref),
    if (hasPrefs) 'lib/src/models/auth_prefs.dart': _emitPrefs(package),
    'lib/src/models/auth_user.dart': _emitUser(package),
    'lib/src/auth_client.dart': observe(
      _emitClient(package),
      clients: const {
        'AuthClient': ObservedTarget(
          kind: 'account',
          id: 'account',
          // The user is in the browser of the provider for as long as it
          // takes.
          untimed: {'signInWithOAuth'},
          reads: {
            'GetAuthUser',
            'GetIdentities',
            'GetMemberships',
            'GetMfaFactors',
            'GetSession',
            'GetSessions',
            'GetUserPhoto',
          },
        ),
      },
    ),
  };

  String _emitProviders() =>
      '''
import 'package:appwrite/enums.dart';

/// The OAuth providers the application signs in through. Each must be turned
/// on in the project.
enum AuthOAuthProvider {
  ${spec.browserProviders.map((provider) => '/// `$provider`\n${enumConstant(provider)}(OAuthProvider.$provider)').join(',\n\n')};

  const AuthOAuthProvider(this.provider);

  /// The provider as the SDK names it.
  final OAuthProvider provider;
}
''';

  String _emitLabels() =>
      '''
import '$_fpdart';

/// The labels of an account that the application knows about.
enum AuthLabel {
  ${enumConstants(spec.labels).entries.map((label) => '/// `${label.key}`\n${label.value}(${literal(label.key)})').join(',\n\n')};

  const AuthLabel(this.value);

  /// The label as the server stores it.
  final String value;

  /// The label the server stores as [value], when the application knows it.
  static Option<AuthLabel> fromValue(String value) => Option.fromNullable(
    values.where((label) => label.value == value).firstOrNull,
  );
}
''';

  String _emitEnum(PrefSpec pref) => emitServerEnum(
    name: enumOf(pref),
    doc: 'The values of the `${pref.name}` preference of an account.',
    values: pref.values,
  );

  String _emitPrefs(String package) {
    final hasOption = spec.prefs.any((pref) => pref.defaultValue == null);
    final enums = [
      for (final pref in spec.prefs)
        if (pref.type == 'enum') enumOf(pref),
    ];
    final unknowns = [
      for (final pref in spec.prefs)
        if (pref.type == 'enum')
          unknownElement(
            pref.name,
            optional: pref.defaultValue == null,
            one: unknownEnum(
              'account.prefs.${pref.name}',
              origin: 'preference',
            ),
          ),
    ];
    final uris = {
      _mappable,
      if (hasOption || enums.isNotEmpty) _core,
      if (hasOption) _fpdart,
      for (final name in enums)
        'package:$package/src/models/${snake(name)}.dart',
    };
    String fieldType(PrefSpec pref) =>
        pref.defaultValue == null ? 'Option<${_typeOf(pref)}>' : _typeOf(pref);
    const changed =
        'To change some of them, give `updatePrefs` of the client a function '
        'that copies the current ones with `copyWith`.';
    const enumValues =
        'A preference with a set of values is an `EnumValue`: the account '
        'may hold a value this build does not know, set by a newer one. Such '
        'a value goes back to the server as it was read. To set a value, '
        'wrap the constant in a `KnownValue`.';
    final intro = [
      'The preferences of an account.',
      changed,
      if (enums.isNotEmpty) enumValues,
    ].join('\n\n');
    return '''
${imports(uris)}

part 'auth_prefs.mapper.dart';

${docComment(intro)}
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: enums)})
class AuthPrefs with AuthPrefsMappable${reportsClause(unknowns)} {
  /// Creates an [AuthPrefs].
  const AuthPrefs({
    ${spec.prefs.map((pref) => 'this.${pref.name} = ${_defaultOf(pref)},').join('\n')}
  });

  /// Deserialization factory from [Map].
  static const AuthPrefs Function(Map<String, dynamic>) fromMap =
      AuthPrefsMapper.fromMap;

  ${spec.prefs.map((pref) => '/// `${pref.name}`${pref.defaultValue == null ? ', when the account has set it' : '; `${pref.defaultValue}` until the account sets it'}.\nfinal ${fieldType(pref)} ${pref.name};').join('\n\n')}
${unknownValuesGetter(unknowns, 'these preferences')}}
''';
  }

  String _emitUser(String package) =>
      '''
${imports({_core, if (!hasPrefs) _fpdart, 'package:$package/src/models/auth_user_id.dart', if (hasLabels) 'package:$package/src/models/auth_label.dart', if (hasPrefs) 'package:$package/src/models/auth_prefs.dart'})}

/// The account of a user of the project.
typedef AuthUser = AuthAccount<AuthUserId, $prefsType, $labelType>;

/// A session of an account.
typedef AuthUserSession = AuthSession<AuthUserId>;

/// The link between an account and its account at an OAuth provider.
typedef AuthUserIdentity = AuthIdentity<AuthUserId>;

/// A short-lived token that proves to another server who the user is.
typedef AuthUserJwt = AuthJwt<AuthUserId>;

/// A target of the account: its email, its phone number or a device.
typedef AuthUserTarget = AuthTarget<AuthUserId>;

/// The email of the account as a target.
typedef AuthUserEmailTarget = AuthEmailTarget<AuthUserId>;

/// The phone number of the account as a target.
typedef AuthUserSmsTarget = AuthSmsTarget<AuthUserId>;

/// A device the server can send push notifications of the account to.
typedef AuthUserPushTarget = AuthPushTarget<AuthUserId>;

/// The place of an account in a team.
typedef AuthUserMembership = AuthMembership<AuthUserId>;

/// Whether somebody is signed in: [AuthUnknown], [SignedOut], [SignedIn] or
/// [MfaRequired].
typedef AuthUserState = AuthState<AuthUser>;
''';

  String _emitClient(String package) {
    final methods = [
      '''
  /// Whether somebody is signed in, now and after every change.
  ///
  /// A new listener gets the current state at once. It is [AuthUnknown]
  /// until [restore] or a sign-in has asked the server.
  ValueStream<AuthUserState> get state => _auth.state;
''',
      '''
  /// Asks the server who is signed in and announces the answer on [state].
  ///
  /// Meant for the start of the application. `None` means nobody is signed
  /// in; that is not a failure. On a failure the state stays as it was.
  TaskEither<GetAuthUserException, Option<AuthUser>> restore() =>
      _auth.restore();
''',
      if (_has('emailPassword')) ...[
        '''
  /// Creates an account. Nobody is signed in by it: sign in afterwards.
  ///
  /// The length of [password] is checked before anything is sent.
  TaskEither<SignUpException, AuthUser> signUp({
    required String email,
    required String password,
    Option<String> name = const Option.none(),
    Option<AuthUserId> userId = const Option.none(),
  }) => _auth.signUp(
    email: email,
    password: password,
    name: name,
    userId: userId,
  );
''',
        '''
  /// Signs in with an email and a password and announces it on [state].
  ///
  /// The session lasts as long as the project allows, or [duration] when it
  /// is given and shorter.
  TaskEither<SignInException, AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
    Option<Duration> duration = const Option.none(),
  }) => _auth.signInWithEmailPassword(
    email: email,
    password: password,
    duration: duration,
  );
''',
      ],
      if (_has('emailOtp')) ...[
        '''
  /// Sends a code that signs in to [email].
  ///
  /// When [email] has no account, the server creates one, with [userId] when
  /// it is given: signing in by a code is signing up too. With [withPhrase]
  /// the email also shows a phrase, returned in the challenge.
  TaskEither<RequestSignInException, EmailSignInChallenge<AuthUserId>>
  sendSignInCode({
    required String email,
    bool withPhrase = false,
    Option<AuthUserId> userId = const Option.none(),
  }) => _auth.sendSignInCode(
    email: email,
    withPhrase: withPhrase,
    userId: userId,
  );
''',
        '''
  /// Signs in with the [code] the user got for [challenge] and announces it
  /// on [state].
  TaskEither<SignInException, AuthUser> signInWithEmailCode(
    EmailSignInChallenge<AuthUserId> challenge, {
    required String code,
  }) => _auth.signInWithEmailCode(challenge, code: code);
''',
      ],
      if (_has('phoneOtp')) ...[
        '''
  /// Sends a code that signs in to [phone] by SMS.
  ///
  /// [phone] is in the international format: a plus and up to fifteen
  /// digits. When [phone] has no account, the server creates one, with
  /// [userId] when it is given: signing in by a code is signing up too.
  ///
  /// A server that has no SMS provider gives [RequestSignInSmsUnavailable],
  /// even for a mock number of the project.
  TaskEither<RequestSignInException, PhoneSignInChallenge<AuthUserId>>
  sendPhoneSignInCode({
    required String phone,
    Option<AuthUserId> userId = const Option.none(),
  }) => _auth.sendPhoneSignInCode(phone: phone, userId: userId);
''',
        '''
  /// Signs in with the [code] the user got by SMS for [challenge] and
  /// announces it on [state]. The phone of the account becomes confirmed.
  TaskEither<SignInException, AuthUser> signInWithPhoneCode(
    PhoneSignInChallenge<AuthUserId> challenge, {
    required String code,
  }) => _auth.signInWithPhoneCode(challenge, code: code);
''',
      ],
      if (_has('magicUrl')) ...[
        '''
  /// Sends a link that signs in to [email].
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. When [email] has no account, the server creates
  /// one, with [userId] when it is given.
  TaskEither<RequestSignInException, MagicLinkSent> sendMagicLink({
    required String email,
    required Uri returnTo,
    bool withPhrase = false,
    Option<AuthUserId> userId = const Option.none(),
  }) => _auth.sendMagicLink(
    email: email,
    returnTo: returnTo,
    withPhrase: withPhrase,
    userId: userId,
  );
''',
        '''
  /// Signs in with the link the user came back by and announces it on
  /// [state].
  TaskEither<SignInException, AuthUser> signInWithMagicLink(
    MagicLinkCallback callback,
  ) => _auth.signInWithMagicLink(callback);
''',
      ],
      if (_has('anonymous'))
        '''
  /// Signs in without credentials, as a new account with no email, and
  /// announces it on [state].
  ///
  /// The account becomes an ordinary one, with the same id, once it is given
  /// an email and a password${_has('emailPassword') ? ' with [updateEmail]' : '; that needs `emailPassword` among the methods of the spec'}.
  TaskEither<SignInException, AuthUser> signInAnonymously() =>
      _auth.signInAnonymously();
''',
      if (_has('oauthBrowser'))
        '''
  /// Signs in through [provider] and announces it on [state].
  ///
  /// Opens the page of the provider in the browser of the system and comes
  /// back once the user has finished there. The provider must be turned on
  /// in the project, and the application must be set up to be opened by the
  /// address `appwrite-callback-<project id>`. [scopes] asks the provider
  /// for more than its default access.
  ///
  /// When somebody is signed in already, the provider account is linked to
  /// that account instead of starting another one. A user who closes the
  /// browser gets [SignInCancelled].
  ///
$_nativeHint
  TaskEither<SignInException, AuthUser> signInWithOAuth({
    required AuthOAuthProvider provider,
    List<String> scopes = const [],
  }) => _auth.signInWithOAuth(provider: provider.provider, scopes: scopes);
''',
      if (_native('google'))
        '''
  /// Signs in with an ID token the application got from Google natively,
  /// for example through Credential Manager on Android, and announces it on
  /// [state]. No browser is involved.
  ///
  /// Pass the [nonce] the token was asked with, when it was asked with one.
  /// The token must be issued for a client id the project knows, and native
  /// sign-in must be turned on for the provider in the project: otherwise
  /// the result is [SignInProviderDisabled].
  ///
$_browserHint
  TaskEither<SignInException, AuthUser> signInWithGoogle({
    required String idToken,
    Option<String> nonce = const Option.none(),
  }) => _auth.signInWithGoogle(idToken: idToken, nonce: nonce);
''',
      if (_native('apple'))
        '''
  /// Signs in with an ID token the application got from Sign in with Apple,
  /// and announces it on [state]. No browser is involved.
  ///
  /// [nonce] is the raw nonce the token was asked with: the server refuses
  /// an Apple token asked without one. Apple gives the name of the user only
  /// on the first authorisation and never inside the token: pass it as
  /// [name] then, or the account stays without a name.
  ///
$_browserHint
  TaskEither<SignInException, AuthUser> signInWithApple({
    required String idToken,
    required String nonce,
    Option<String> name = const Option.none(),
  }) => _auth.signInWithApple(
    idToken: idToken,
    nonce: nonce,
    name: name,
  );
''',
      for (final provider in spec.functionProviders.keys)
        '''
  /// Signs in with [token], which the application got from the SDK of
  /// ${pascal(provider)}, and announces it on [state]. No browser is involved.
  ///
  /// The server of Appwrite does not take the tokens of ${pascal(provider)}, so the
  /// client sends [token] to the function `$authFunctionId`, which
  /// `awgen deploy` puts on the server. The function asks
  /// ${pascal(provider)} whose token it is, finds or creates the account and issues
  /// a one-time secret; the client trades it for a session at once.
  ///
  /// A token ${pascal(provider)} does not know, or one issued for another
  /// application than the `clientId` of the spec, gives
  /// [SignInInvalidToken]. An email that belongs to an account not created
  /// through ${pascal(provider)} gives [SignInAccountExists]. A function that is
  /// not deployed gives [SignInProviderDisabled].
  ///
$_browserHint
  TaskEither<SignInException, AuthUser> signInWith${pascal(provider)}({
    required String token,
  }) => _auth.signInWithFunction(
    functionId: '$authFunctionId',
    provider: '$provider',
    token: token,
  );
''',
      if (_has('customToken'))
        '''
  /// Signs in with a secret a server of the application issued for the
  /// account with [userId], and announces it on [state].
  ///
  /// This is the way in for a provider the server of Appwrite does not take
  /// tokens of, such as Yandex: the application signs in with the native SDK
  /// of the provider, its own server checks the result and issues a token
  /// for the account, and the client trades it here for a session.
  TaskEither<SignInException, AuthUser> signInWithCustomToken({
    required AuthUserId userId,
    required String secret,
  }) => _auth.signInWithCustomToken(userId: userId, secret: secret);
''',
      '''
  /// Ends the current session and announces it on [state]. A session that
  /// has ended already is a success too.
  TaskEither<SignOutException, Unit> signOut() => _auth.signOut();
''',
      '''
  /// Ends every session of the account, on every device, and announces it on
  /// [state].
  TaskEither<SignOutException, Unit> signOutEverywhere() =>
      _auth.signOutEverywhere();
''',
      '''
  /// Ends every session of the account except the current one: signs the
  /// account out on all the other devices. Returns how many sessions were
  /// ended. The state does not change.
  ///
  /// The sessions are ended one after another. When one of them fails, the
  /// ones before it are already ended; calling again ends the rest.
  TaskEither<SignOutException, int> signOutOtherSessions() =>
      _auth.signOutOtherSessions();
''',
      '''
  /// Ends the session with [sessionId], which is another session of the
  /// account. The state does not change; to end the current session use
  /// [signOut].
  TaskEither<SignOutException, Unit> endSession({
    required SessionId sessionId,
  }) => _auth.endSession(sessionId: sessionId);
''',
      '''
  /// Reads the sessions of the account, on every device.
  TaskEither<GetSessionsException, List<AuthUserSession>> getSessions() =>
      _auth.getSessions();
''',
      '''
  /// Reads one session of the account: the one with [sessionId], or the one
  /// the requests are made with when it is left out.
  TaskEither<GetSessionException, AuthUserSession> getSession({
    Option<SessionId> sessionId = const Option.none(),
  }) => _auth.getSession(sessionId: sessionId);
''',
      '''
  /// Refreshes a session: the one with [sessionId], or the current one when
  /// it is left out. For a session started through an OAuth provider the
  /// server asks the provider for a fresh access token.
  TaskEither<RefreshSessionException, AuthUserSession> refreshSession({
    Option<SessionId> sessionId = const Option.none(),
  }) => _auth.refreshSession(sessionId: sessionId);
''',
      '''
  /// Deactivates the account of the signed-in user and announces
  /// [SignedOut]. The account is blocked: nobody can sign in to it, and its
  /// sessions stop working. The data stays.
  ///
  /// The user cannot undo this, and a client cannot delete an account: only
  /// a server key unblocks or deletes it.
  TaskEither<DeactivateAccountException, Unit> deactivateAccount() =>
      _auth.deactivateAccount();
''',
      '''
  /// Reads the photo of a user as the bytes of an image: of [userId], or of
  /// the signed-in user when [userId] is left out.
  ///
  /// The server picks the photo itself: the photo of an OAuth provider the
  /// user signed in through, then Gravatar, then Libravatar, then the
  /// initials of the name, then a placeholder. So there is always a picture.
  TaskEither<GetUserPhotoException, Uint8List> getPhoto({
    Option<AuthUserId> userId = const Option.none(),
    UserPhoto photo = const UserPhoto(),
  }) => _auth.getPhoto(userId: userId, photo: photo);
''',
      '''
  /// The direct link to the photo of [userId], ready for `Image.network`.
  ///
  /// Nothing is requested. The link carries no session: the server gives
  /// the photo of any user of the project to whoever asks by id.
  Uri photoUrl({
    required AuthUserId userId,
    UserPhoto photo = const UserPhoto(),
  }) => _auth.photoUrl(userId: userId, photo: photo);
''',
      '''
  /// Changes the name of the account and announces it on [state].
  TaskEither<UpdateAuthUserException, AuthUser> updateName({
    required String name,
  }) => _auth.updateName(name: name);
''',
      if (_has('emailPassword')) ...[
        '''
  /// Changes the email of the account and announces it on [state].
  ///
  /// [password] is the current password: the server asks for it to confirm.
  /// For an anonymous account, which has none, it is the password the
  /// account gets: this is how it becomes an ordinary account.
  TaskEither<UpdateAuthUserException, AuthUser> updateEmail({
    required String email,
    required String password,
  }) => _auth.updateEmail(email: email, password: password);
''',
        '''
  /// Changes the password of the account.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<UpdateAuthUserException, AuthUser> updatePassword({
    required String newPassword,
    required String currentPassword,
  }) => _auth.updatePassword(
    newPassword: newPassword,
    currentPassword: currentPassword,
  );
''',
      ],
      if (hasPrefs)
        '''
  /// Changes the preferences of the account and announces it on [state].
  ///
  /// [change] gets the preferences as they are on the server now and returns
  /// them as they should be, for example with `copyWith`. Only what it
  /// changes is written: the server replaces the preferences whole, so they
  /// are read first, and the ones this build does not know and the ones
  /// another device has changed since stay as they are. Calls made at once
  /// are carried out one after another.
  TaskEither<UpdateAuthUserException, AuthUser> updatePrefs(
    AuthPrefs Function(AuthPrefs current) change,
  ) => _auth.updatePrefs(change);
''',
      if (_offers('emailVerification')) ...[
        '''
  /// Sends a code to the email of the signed-in account, to verify it.
  ///
  /// With [withPhrase] the email also shows a phrase, returned in the
  /// challenge: showing it in the application lets the user tell a real
  /// email from a forged one.
  TaskEither<
    RequestEmailVerificationException,
    EmailVerificationChallenge<AuthUserId>
  >
  sendEmailVerificationCode({bool withPhrase = false}) =>
      _auth.sendEmailVerificationCode(withPhrase: withPhrase);
''',
        '''
  /// Verifies the email with the [code] the user got for [challenge], and
  /// announces the account on [state].
  TaskEither<ConfirmEmailVerificationException, Unit>
  confirmEmailVerificationCode(
    EmailVerificationChallenge<AuthUserId> challenge, {
    required String code,
  }) => _auth.confirmEmailVerificationCode(challenge, code: code);
''',
        '''
  /// Sends a link to the email of the signed-in account, to verify it.
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. Returns when the link stops working.
  TaskEither<RequestEmailVerificationException, DateTime>
  sendEmailVerificationLink({required Uri returnTo}) =>
      _auth.sendEmailVerificationLink(returnTo: returnTo);
''',
        '''
  /// Verifies the email with the link the user came back by, and announces
  /// the account on [state] when somebody is signed in.
  TaskEither<ConfirmEmailVerificationException, Unit> confirmEmailVerification(
    EmailVerificationCallback callback,
  ) => _auth.confirmEmailVerification(callback);
''',
      ],
      if (_offers('phoneVerification')) ...[
        '''
  /// Changes the phone of the account and announces it on [state]. The new
  /// phone is not confirmed: confirm it with [sendPhoneVerificationCode].
  ///
  /// [phone] is in the international format: a plus and up to fifteen
  /// digits. [password] is the current password: the server asks for it to
  /// confirm. A phone another account holds gives
  /// [UpdateAuthUserAlreadyExists].
  TaskEither<UpdateAuthUserException, AuthUser> updatePhone({
    required String phone,
    required String password,
  }) => _auth.updatePhone(phone: phone, password: password);
''',
        '''
  /// Sends a code by SMS to the phone of the signed-in account, to verify
  /// it.
  ///
  /// An account without a phone gives [RequestPhoneVerificationNoPhone]: set
  /// one with [updatePhone] first.
  TaskEither<
    RequestPhoneVerificationException,
    PhoneVerificationChallenge<AuthUserId>
  >
  sendPhoneVerificationCode() => _auth.sendPhoneVerificationCode();
''',
        '''
  /// Verifies the phone with the [code] the user got by SMS for [challenge],
  /// and announces the account on [state].
  TaskEither<ConfirmPhoneVerificationException, Unit>
  confirmPhoneVerificationCode(
    PhoneVerificationChallenge<AuthUserId> challenge, {
    required String code,
  }) => _auth.confirmPhoneVerificationCode(challenge, code: code);
''',
      ],
      if (_offers('mfa')) ...[
        '''
  /// The second factors the account can use. Works both for a signed-in
  /// account and while a sign-in waits for its second factor.
  TaskEither<GetMfaFactorsException, Set<MfaFactor>> getMfaFactors() =>
      _auth.getMfaFactors();
''',
        '''
  /// Starts a challenge for [factor]. For [MfaFactor.email] and
  /// [MfaFactor.phone] the server sends a code; for an authenticator and a
  /// recovery code nothing is sent, the user already has the code.
  ///
  /// Needed to finish a sign-in in the [MfaRequired] state, and before what
  /// the server guards with a fresh second factor: reading the recovery
  /// codes and removing the authenticator.
  TaskEither<StartMfaChallengeException, MfaChallenge> startMfaChallenge({
    required MfaFactor factor,
  }) => _auth.startMfaChallenge(factor: factor);
''',
        '''
  /// Confirms [challenge] with the [code] of its factor, reads the account
  /// and announces it on [state] as [SignedIn].
  ///
  /// A code of an authenticator works once: the one that confirmed the
  /// authenticator a moment ago is refused, wait for the next.
  TaskEither<ConfirmMfaChallengeException, AuthUser> confirmMfaChallenge(
    MfaChallenge challenge, {
    required String code,
  }) => _auth.confirmMfaChallenge(challenge, code: code);
''',
        '''
  /// Turns the second factor on for the account and announces it on
  /// [state]. From the next sign-in on, signing in fails with
  /// [SignInMfaRequired] and the state becomes [MfaRequired] until a
  /// challenge is confirmed.
  ///
  /// Add a factor first: an authenticator, a verified email or a verified
  /// phone. The server turns it on even without one.
  TaskEither<UpdateAuthUserException, AuthUser> enableMfa() =>
      _auth.enableMfa();
''',
        '''
  /// Turns the second factor off for the account and announces it on
  /// [state].
  TaskEither<UpdateAuthUserException, AuthUser> disableMfa() =>
      _auth.disableMfa();
''',
        '''
  /// Starts adding an authenticator application to the account: returns the
  /// secret to show the user. Calling it again replaces the secret. The
  /// authenticator counts only after [confirmMfaAuthenticator].
  TaskEither<MfaAuthenticatorException, MfaAuthenticatorSetup>
  addMfaAuthenticator() => _auth.addMfaAuthenticator();
''',
        '''
  /// Confirms the authenticator with a [code] it shows, and announces the
  /// account on [state].
  TaskEither<MfaAuthenticatorException, Unit> confirmMfaAuthenticator({
    required String code,
  }) => _auth.confirmMfaAuthenticator(code: code);
''',
        '''
  /// Removes the authenticator from the account. The server asks for a
  /// second factor confirmed in this session first:
  /// [MfaAuthenticatorChallengeRequired] otherwise.
  TaskEither<MfaAuthenticatorException, Unit> removeMfaAuthenticator() =>
      _auth.removeMfaAuthenticator();
''',
        '''
  /// Creates the recovery codes of the account: each signs in once in place
  /// of a second factor. Show them to the user to keep. An account that has
  /// them already gives [MfaRecoveryCodesAlreadyExist].
  TaskEither<MfaRecoveryCodesException, List<String>>
  createMfaRecoveryCodes() => _auth.createMfaRecoveryCodes();
''',
        '''
  /// Reads the recovery codes that are left. The server asks for a second
  /// factor confirmed in this session first:
  /// [MfaRecoveryCodesChallengeRequired] otherwise.
  TaskEither<MfaRecoveryCodesException, List<String>> getMfaRecoveryCodes() =>
      _auth.getMfaRecoveryCodes();
''',
        '''
  /// Replaces the recovery codes with new ones: the old stop working. The
  /// server asks for a second factor confirmed in this session first.
  TaskEither<MfaRecoveryCodesException, List<String>>
  regenerateMfaRecoveryCodes() => _auth.regenerateMfaRecoveryCodes();
''',
      ],
      if (_offers('identities')) ...[
        '''
  /// Reads the identities of the account: the accounts at OAuth providers
  /// it is linked to. The server links one when the user signs in through a
  /// provider with [signInWithOAuth] or natively with Google or Apple.
  ///
  /// A provider that signs in through the deployed function, such as Yandex,
  /// is not here: the server keeps no identity for it.
  TaskEither<GetIdentitiesException, List<AuthUserIdentity>> getIdentities() =>
      _auth.getIdentities();
''',
        '''
  /// Removes the identity with [identityId]: unlinks the account from the
  /// provider. The sessions stay; signing in through the provider again
  /// links it back when the emails match.
  ///
  /// The server removes even the last way in: an account without a password
  /// and without identities can be signed in to only by a code or a link to
  /// its email or phone.
  TaskEither<RemoveIdentityException, Unit> removeIdentity({
    required IdentityId identityId,
  }) => _auth.removeIdentity(identityId: identityId);
''',
      ],
      if (_offers('jwt'))
        '''
  /// Creates a JWT: a short-lived token that proves to another server who
  /// the user is. Send it to the backend of the application or to a
  /// function; the server SDK takes it with `setJWT` and acts as the user.
  ///
  /// It lives for [lifetime], fifteen minutes when left out, and at most an
  /// hour; and no longer than the session it was made in. The lifetime is
  /// checked before anything is sent: [CreateJwtInvalidLifetime].
  TaskEither<CreateJwtException, AuthUserJwt> createJwt({
    Option<Duration> lifetime = const Option.none(),
  }) => _auth.createJwt(lifetime: lifetime);
''',
      if (_offers('push')) ...[
        '''
  /// Registers the device for the push notifications of the account.
  ///
  /// [token] is what the push service of the device gave the application: a
  /// registration token of FCM or a device token of APNs. [providerId] binds
  /// the target to one messaging provider of the project. Registering a
  /// token the account has already returns the target it has.
  TaskEither<PushTargetException, AuthUserPushTarget> registerPushTarget({
    required String token,
    Option<String> providerId = const Option.none(),
    Option<PushTargetId> targetId = const Option.none(),
  }) => _auth.registerPushTarget(
    token: token,
    providerId: providerId,
    targetId: targetId,
  );
''',
        '''
  /// Replaces the token of the push target [targetId] with [token]: the
  /// push service gives a new one from time to time.
  TaskEither<PushTargetException, AuthUserPushTarget> updatePushTarget({
    required PushTargetId targetId,
    required String token,
  }) => _auth.updatePushTarget(targetId: targetId, token: token);
''',
        '''
  /// Removes the push target [targetId]: the device gets no more push
  /// notifications of the account. Do it before signing out.
  TaskEither<PushTargetException, Unit> removePushTarget({
    required PushTargetId targetId,
  }) => _auth.removePushTarget(targetId: targetId);
''',
      ],
      if (_offers('memberships'))
        '''
  /// Reads the teams the account is a member of, with its roles in each.
  TaskEither<GetMembershipsException, List<AuthUserMembership>>
  getMemberships() => _auth.getMemberships();
''',
      if (_offers('watch'))
        '''
  /// While somebody listens, follows the account on the server through
  /// Realtime and announces on [state] what happens to it elsewhere: the
  /// session is ended on another device, the account is blocked, its name is
  /// changed. The stream itself gives only what went wrong, and goes on.
  ///
  /// Without a listener nothing is watched, and no connection is held. Listen
  /// for as long as it is needed, the whole life of the application or one
  /// screen; signing in and out meanwhile is taken care of. The server is asked
  /// about the account when the watching starts and when an event comes.
  ///
  /// What happens while the connection is lost is not noticed: the server does
  /// not send it again. The next request about the account, or [restore],
  /// tells. The connection is shared by the streams of one [Realtime] and stays
  /// with the one it was opened for: when the application has streams before
  /// signing in, give this client a [Realtime] of its own.
  Stream<WatchException> watchAccount() => _auth.watch(timeout: _timeout);
''',
      if (_offers('passwordRecovery')) ...[
        '''
  /// Sends a code to [email], to reset the password of its account. Nobody
  /// needs to be signed in.
  ///
  /// The server answers the same whether or not [email] has an account.
  TaskEither<RequestRecoveryException, RecoveryChallenge<AuthUserId>>
  sendRecoveryCode({required String email, bool withPhrase = false}) =>
      _auth.sendRecoveryCode(email: email, withPhrase: withPhrase);
''',
        '''
  /// Sets [newPassword] with the [code] the user got for [challenge]. Nobody
  /// is signed in by it: sign in afterwards.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<ConfirmRecoveryException, Unit> confirmRecoveryCode(
    RecoveryChallenge<AuthUserId> challenge, {
    required String code,
    required String newPassword,
  }) => _auth.confirmRecoveryCode(
    challenge,
    code: code,
    newPassword: newPassword,
  );
''',
        '''
  /// Sends a link to [email], to reset the password of its account. Nobody
  /// needs to be signed in.
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. Returns when the link stops working. The server
  /// answers the same whether or not [email] has an account.
  TaskEither<RequestRecoveryException, DateTime> sendRecoveryLink({
    required String email,
    required Uri returnTo,
  }) => _auth.sendRecoveryLink(email: email, returnTo: returnTo);
''',
        '''
  /// Sets [newPassword] with the link the user came back by. Nobody is
  /// signed in by it: sign in afterwards.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<ConfirmRecoveryException, Unit> confirmRecovery(
    RecoveryCallback callback, {
    required String newPassword,
  }) => _auth.confirmRecovery(callback, newPassword: newPassword);
''',
      ],
      '''
  /// Stops announcing on [state].
  Future<void> close() => _auth.close();
''',
    ];
    final uris = {
      'dart:typed_data',
      'package:appwrite/appwrite.dart',
      _core,
      _fpdart,
      'package:$package/src/models/models.dart',
    };
    return '''
${imports(uris)}

/// Client for the account of the user: signing up, in and out, and what the
/// user changes about the account.
///
/// The client keeps the state of signing in and announces every change of it
/// on [state]. One instance must serve the whole application.
class AuthClient {
  /// Creates an [AuthClient].
  ///
  /// With a [store], the account of the signed-in user is kept between the
  /// launches of the application: [restore] announces the kept account at
  /// once, as [SignedIn] that is not confirmed, and then the answer of the
  /// server. Without one nothing is kept.
  AuthClient({
    required Account account,
    ${_offers('watch') ? 'required Realtime realtime,' : ''}
    Option<AuthStore> store = const Option.none(),
  }) : _auth = AccountAuth(
        store: store,
        ${_offers('watch') ? 'realtime: Option.of(realtime),' : ''}
        account: account,
        toId: AuthUserId.new,
        toPrefs: ${hasPrefs ? 'AuthPrefs.fromMap' : '(_) => unit'},
        fromPrefs: ${hasPrefs ? '(prefs) => prefs.toMap()' : '(_) => const {}'},
        toLabel: ${hasLabels ? 'AuthLabel.fromValue' : '(_) => const Option.none()'},
      );

  /// The shortest password the server accepts.
  static const minimumPasswordLength = 8;

  /// The longest password the server accepts.
  static const maximumPasswordLength = 256;

  final AccountAuth<AuthUserId, $prefsType, $labelType> _auth;

${methods.join('\n')}
}
''';
  }
}
