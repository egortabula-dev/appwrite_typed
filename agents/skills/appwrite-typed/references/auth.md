# Auth

The account of the signed-in user on the Flutter client: the `auth` section of
the spec, the generated `AuthClient` and its state stream, every way to sign
in, sessions, MFA, passkeys, verification and recovery, the user photo, typed
prefs and labels, and what each failure means. Read it when the application
signs users in or reads and changes their account. All of it lives in
`appwrite_typed` (package `appwrite`); the server side is in [server.md](server.md).

## Contents

- [The `auth` section of the spec](#the-auth-section-of-the-spec)
- [What is generated](#what-is-generated)
- [Create the client](#create-the-client)
- [Start-up and the state stream](#start-up-and-the-state-stream)
- [Keep the account between launches: AuthStore](#keep-the-account-between-launches-authstore)
- [Sign up and sign in with email and password](#sign-up-and-sign-in-with-email-and-password)
- [Sign in with a code or a link](#sign-in-with-a-code-or-a-link)
- [Anonymous accounts](#anonymous-accounts)
- [OAuth in the browser](#oauth-in-the-browser)
- [Native sign-in: Google and Apple](#native-sign-in-google-and-apple)
- [Native sign-in through the function: Yandex](#native-sign-in-through-the-function-yandex)
- [Custom tokens](#custom-tokens)
- [Passkeys](#passkeys)
- [Second factor (MFA)](#second-factor-mfa)
- [Sign out and sessions](#sign-out-and-sessions)
- [Change the account](#change-the-account)
- [Prefs and labels](#prefs-and-labels)
- [Email verification and password recovery](#email-verification-and-password-recovery)
- [JWT](#jwt)
- [Identities](#identities)
- [User photo](#user-photo)
- [Deactivation, push targets, watching the account](#deactivation-push-targets-watching-the-account)
- [Failures and what to do](#failures-and-what-to-do)
- [Tests](#tests)
- [On the server](#on-the-server)
- [Not supported / limits](#not-supported--limits)
- [See also](#see-also)

## The `auth` section of the spec

The account has no schema on the server, so nothing is pulled into the
snapshot. The spec says which ways to sign in the client offers and what
differs between projects: labels and prefs. Real example:
`examples/blog/appwrite_typed.yaml`, package `auth_client`.

```yaml
packages:
  auth_client:
    auth:
      methods:
        - emailPassword
        - emailOtp
        - phoneOtp
        - magicUrl
        - anonymous
        - oauthBrowser: [google, apple, yandex, github]
        - oauthNative:
            - google
            - apple
            - yandex: {clientId: 8cb5a2c753d2462da461fc2dc74047a1}
        - customToken
        - passkey
      features: [emailVerification, phoneVerification, passwordRecovery, mfa,
                 identities, jwt, passkeys, push, watch]
      labels: [admin, premium]
      prefs:
        theme: { type: enum, values: [light, dark], default: light }
        locale: string
        onboarded: { type: bool, default: false }
    teams: { ... }   # optional, see teams.md; needs auth in the same package
```

Keys of `auth`: `methods` (required, non-empty), `features`, `labels`,
`prefs`. Nothing else is accepted.

`methods` — each gives its client methods, and only listed ones exist:

| Method | Client methods |
|---|---|
| `emailPassword` | `signUp`, `signInWithEmailPassword`, `updateEmail`, `updatePassword` |
| `emailOtp` | `sendSignInCode`, `signInWithEmailCode` |
| `phoneOtp` | `sendPhoneSignInCode`, `signInWithPhoneCode` |
| `magicUrl` | `sendMagicLink`, `signInWithMagicLink` |
| `anonymous` | `signInAnonymously` |
| `oauthBrowser: [providers]` | `signInWithOAuth`, `createOAuthToken`, enum `AuthOAuthProvider` |
| `oauthNative: [google, apple]` | `signInWithGoogle`, `signInWithApple` |
| `oauthNative: [{yandex: {clientId: ...}}]` | `signInWithYandex` (through the deployed function) |
| `customToken` | `signInWithCustomToken` |
| `passkey` | `signInWithPasskey` |

- `oauthBrowser` needs a provider list; any of the 53 providers of the SDK
  `appwrite` (`google`, `apple`, `github`, `yandex`, `microsoft`, `discord`,
  `oidc`, ...). A provider not listed cannot be called.
- `oauthNative` takes `google` and `apple` as bare names (the server checks
  their ID tokens), and `yandex` only as `{yandex: {clientId: <id>}}` (the
  function checks the token, see below). No other provider: use
  `customToken`. A provider may be in both `oauthBrowser` and `oauthNative`.

`features` — what the client offers besides signing in:

| Feature | Client methods |
|---|---|
| `emailVerification` | `sendEmailVerificationCode`, `confirmEmailVerificationCode`, `sendEmailVerificationLink`, `confirmEmailVerification` |
| `phoneVerification` | `updatePhone`, `sendPhoneVerificationCode`, `confirmPhoneVerificationCode` |
| `passwordRecovery` | `sendRecoveryCode`, `confirmRecoveryCode`, `sendRecoveryLink`, `confirmRecovery` |
| `mfa` | `getMfaFactors`, `startMfaChallenge`, `confirmMfaChallenge`, `enableMfa`, `disableMfa`, `addMfaAuthenticator`, `confirmMfaAuthenticator`, `removeMfaAuthenticator`, `createMfaRecoveryCodes`, `getMfaRecoveryCodes`, `regenerateMfaRecoveryCodes` |
| `identities` | `getIdentities`, `removeIdentity` |
| `jwt` | `createJwt` |
| `passkeys` | `getPasskeys`, `addPasskey`, `renamePasskey`, `removePasskey` |
| `push` | `registerPushTarget`, `updatePushTarget`, `removePushTarget` |
| `watch` | `watchAccount`; the constructor then requires `realtime` |
| `accountSwitching` | `openDevice`, `getDevice`, `switchAccount`, `signOutOnDevice` (Appwrite 2.8+) |

`memberships` is no longer a feature: the generator stops and tells you to
declare `teams:` next to `auth:` (`getMemberships` is on the teams client).

Always present, whatever the spec says: `restore`, `state`, `signOut`,
`signOutEverywhere`, `signOutOtherSessions`, `endSession`, `getSessions`,
`getSession`, `refreshSession`, `deactivateAccount`, `getPhoto`, `photoUrl`,
`updatePhoto`, `deletePhoto`, `updateName`, `close`; `updatePrefs` when
`prefs` is declared; `acceptTeamInvitation` when `teams` is declared.

`labels` — a list of label names the application knows. `prefs` — a map of
name (lowerCamelCase, not `unknownValues`) to a type, or to
`{type, values, default}`. Types: `string`, `int`, `double`, `bool`, `enum`
(`values` required with `enum` and only with it). The default must fit the
type.

## What is generated

In `<package>/lib/src/` (see `examples/blog/auth_client/lib`):

- `auth_client.dart` — `AuthClient`, a thin wrapper over the core
  `AccountAuth` that fixes the id, prefs and label types.
- `models/auth_user_id.dart` — `extension type const AuthUserId(String value)`.
- `models/auth_user.dart` — typedefs:
  `AuthUser = AuthAccount<AuthUserId, AuthPrefs, AuthLabel>`,
  `AuthUserSession = AuthSession<AuthUserId>`,
  `AuthUserIdentity`, `AuthUserJwt`, `AuthUserTarget`, `AuthUserEmailTarget`,
  `AuthUserSmsTarget`, `AuthUserPushTarget`, and
  `AuthUserState = AuthState<AuthUser>`.
- `models/auth_label.dart` — `enum AuthLabel` with `value` and
  `static Option<AuthLabel> fromValue(String)` (only with `labels`).
- `models/auth_prefs.dart` — `AuthPrefs` (dart_mappable, `copyWith`,
  `fromMap`/`toMap`), and an enum per `enum` pref, named
  `Auth<PrefName>` (`AuthTheme`). Only with `prefs`; otherwise the prefs type
  is `Unit`, and without labels the label type is `Never`.
- `models/auth_oauth_provider.dart` — `enum AuthOAuthProvider` of the
  `oauthBrowser` list (only with `oauthBrowser`).
- `lib/testing.dart` — `fakeAuthUser(...)` for tests.

The barrel `package:<package>/<package>.dart` re-exports
`package:appwrite_typed/appwrite_typed.dart`, so all core types below
(`SignedIn`, `SignInException`, `MfaFactor`, ...) come with it.
`Account`, `Realtime`, `Teams`, `InputFile`, `Client` come from
`package:appwrite/appwrite.dart`, which the app imports itself.

**Name clash.** The core exports a `Column` type (table column). In a file
that also imports Flutter widgets, import the client with `hide Column`:

```dart
import 'package:auth_client/auth_client.dart' hide Column;
```

## Create the client

```dart
final client = Client().setEndpoint(endpoint).setProject(projectId);

final auth = AuthClient(
  account: Account(client),
  realtime: Realtime(client), // only when `watch` is in features
  teams: Teams(client),       // only when the package declares `teams`
  store: Some(PrefsAuthStore(prefs)), // optional, see AuthStore
);
```

- **One instance for the whole app.** It holds the sign-in state; two
  instances would disagree. Call `close()` when it is no longer needed.
- Optional named parameters on every generated client: `observer`
  (`Option<ClientObserver>`, hears every call), `timeout`
  (`Option<Duration>`, default `Some(defaultCallTimeout)` = 30 s; `None` waits
  forever; a timeout gives the `…TimedOut` variant), `retry`
  (`Option<RetryPolicy>`, default `None`; applies only to the reads:
  `restore`, `getSessions`, `getSession`, `getMfaFactors`, `getIdentities`,
  `getPhoto`). See [errors.md](errors.md).
- No timeout on `signInWithOAuth`, `createOAuthToken`, `signInWithPasskey`,
  `addPasskey`, `updatePhoto`: the user may stay in the browser or on the
  passkey sheet, and a photo can take minutes.
- `AuthClient.minimumPasswordLength` (8) and `maximumPasswordLength` (256)
  are constants for form validation.

## Start-up and the state stream

```dart
// Who is signed in? Right(None) means nobody: not a failure.
final restored = await auth.restore().run();

auth.state.listen((state) => switch (state) {
  AuthUnknown() => showSplash(),
  SignedOut() => goToWelcome(),
  MfaRequired(:final factors) => goToSecondFactor(factors),
  SignedIn(:final user, :final isConfirmed) => goToHome(user),
});
```

- `state` is a `ValueStream<AuthUserState>` (rxdart): it has `.value`, and a
  new listener gets the current state at once. It starts as `AuthUnknown`.
- Four states, sealed: `AuthUnknown`, `SignedOut`, `SignedIn(user,
  isConfirmed)`, `MfaRequired(factors)`. A `switch` without `MfaRequired`
  does not compile when MFA is possible; handle it even if you do not offer
  `mfa`, or route it to sign-out.
- What changes it: `restore`, every sign-in, sign-out, `updateName`,
  `updateEmail`, `updatePassword`, `updatePhone`, `updatePrefs`,
  `enableMfa`/`disableMfa`, `confirmMfaChallenge`, the verification confirms,
  `deactivateAccount`, `acceptTeamInvitation`, and `watchAccount` events.
  `signUp`, `signOutOtherSessions`, `endSession` and `createOAuthToken` do not.
- On a failure the state stays as it was, with these exceptions:
  - **Session ended elsewhere.** If any account call comes back with
    `general_unauthorized_scope` (session gone: other device, expiry) or
    `user_blocked`, the state becomes `SignedOut` by itself; the method still
    returns its own `…NotSignedIn` or `…Blocked`. Use `…Blocked` to tell the
    user why they were signed out. A wrong password, a pending second factor
    or a network error never sign anyone out: the client looks at the error
    type, not at the 401 code.
  - `restore` on a blocked account: `GetAuthUserBlocked`, state `SignedOut`.
  - `restore` on a session waiting for its second factor:
    `GetAuthUserMfaRequired(factors)`, state `MfaRequired(factors)`.
- **Table and file requests do not tell.** With an ended session the server
  answers them as to a guest: private lists come back empty, `get` gives
  `NotFound`, writes give `Forbidden`. An app that rarely touches the account
  learns about the ended session at the next `restore`, or at once with
  `watchAccount`.
- After an account is unblocked, its old session works again: a new sign-in
  gives `SignInAlreadySignedIn`, `restore` returns the account (see below
  for why a sign-in should sign out and retry instead).

## Keep the account between launches: AuthStore

Pass a store to show the last account at once on start-up, and to know who
is signed in without network. Without a store nothing is kept.

```dart
final class PrefsAuthStore implements AuthStore {
  const PrefsAuthStore(this._prefs);

  static const _key = 'auth.account';
  final SharedPreferences _prefs;

  @override
  Future<Option<String>> read() async =>
      Option.fromNullable(_prefs.getString(_key));

  @override
  Future<void> write(String account) => _prefs.setString(_key, account);

  @override
  Future<void> clear() => _prefs.remove(_key);
}
```

| What happened | `state` | Store |
|---|---|---|
| `restore` with a kept account | at once `SignedIn(user, isConfirmed: false)` | unchanged |
| Server confirmed | `SignedIn(isConfirmed: true)`, fresh data | rewritten |
| Server: nobody signed in | `SignedOut` | cleared |
| Account blocked | `SignedOut`, `restore` gives `GetAuthUserBlocked` | cleared |
| No network, an account kept | stays `SignedIn(isConfirmed: false)`, `restore` returns the failure | unchanged |
| No network, nothing kept (first launch, after sign-out, no store) | stays `AuthUnknown`, `restore` returns `GetAuthUserNoConnection` or `…TimedOut` | unchanged |
| Sign-in, name/email/prefs change | `SignedIn` | rewritten |
| Sign-out | `SignedOut` | cleared |

- `isConfirmed: false` means "from the last launch, the server has not
  answered". The account may have been renamed, lost a label, signed out or
  blocked since. Whether to grant access or show label-gated screens on it is
  the repository's decision.
- What is kept is one JSON string: id, name, email, phone, labels, prefs and
  targets (incl. push tokens). No session and nothing that signs in: the SDK
  keeps the session itself. It is personal data; prefer an encrypted store
  (`flutter_secure_storage` or similar).
- A kept account that no longer decodes (spec changed) is dropped silently.
  A store that throws costs only the cached account.
- `InMemoryAuthStore([Option<String> kept])` is in the core, for tests.
- **Nothing kept and no network: the state never leaves `AuthUnknown`.**
  The client announces only what it knows, and it knows nothing until the
  server answers or something is kept; it does not retry by itself. A screen
  that waits for `state` to leave `AuthUnknown` (a splash) waits for ever.
  Decide in the repository: after a failed `restore` with the state still
  `AuthUnknown`, treat the user as signed out (show sign-in, or an offline
  screen), and call `restore` again later (on a retry button, when the
  network is back). A sign-in or a later successful `restore` moves the
  state on as usual.

<!-- app-names: AuthRepository -->
```dart
/// Who is signed in at start-up, never `AuthUnknown` after it.
Future<AuthUserState> start() async {
  final restored = await _auth.restore().run();
  final state = _auth.state.value;
  return switch ((restored, state)) {
    // Nothing kept and the server not reached: nobody known to be signed in.
    (Left(), AuthUnknown()) => const SignedOut(),
    _ => state,
  };
}
```

Both offline cases can be tested without a server: [testing.md, Test the
kept account offline](testing.md#test-the-kept-account-offline).

## Sign up and sign in with email and password

```dart
final created = await auth
    .signUp(email: email, password: password, name: Some(name))
    .run(); // Either<SignUpException, AuthUser>; nobody is signed in yet

// In a repository: map every variant to the app's own failure, so a
// variant added by a later version stops the build here.
TaskEither<SignInFailure, AuthUser> signIn(String email, String password) {
  TaskEither<SignInException, AuthUser> attempt() =>
      _auth.signInWithEmailPassword(email: email, password: password);
  return attempt()
      .orElse<SignInException>(
        (failure) => switch (failure) {
          // A session is left on this device, maybe of another account:
          // end it and try once more with what the user typed.
          SignInAlreadySignedIn() => _auth
              .signOut()
              .orElse<SignInException>((_) => TaskEither.right(unit))
              .flatMap((_) => attempt()),
          _ => TaskEither.left(failure),
        },
      )
      .mapLeft(_fromSignIn);
  // On success the state is SignedIn already; the screen follows `state`.
}

static SignInFailure _fromSignIn(SignInException failure) => switch (failure) {
  SignInInvalidCredentials() => const WrongCredentials(),
  SignInMfaRequired(:final factors) => NeedsSecondFactor(factors), // state is MfaRequired too
  SignInBlocked() => const AccountBlocked(),
  SignInPasswordResetRequired() => const NeedsPasswordReset(),
  SignInRateLimited() => const TryLater(),
  SignInNoConnection() || SignInTimedOut() => const Offline(),
  // Project settings: the method or provider is off, the user cap is hit.
  SignInMethodDisabled() ||
  SignInProviderDisabled() ||
  SignInUserLimitReached() => const SignInUnavailable(),
  // Not possible with email and password; listed so that a new variant
  // still stops the build here.
  SignInCancelled() ||
  SignInProviderFailed() ||
  SignInAccountExists() ||
  SignInInvalidToken() => SignInBroken(failure),
  // Still there after signOut and one retry.
  SignInAlreadySignedIn() => SignInBroken(failure),
  SignInMalformedUser() ||
  SignInRejected() ||
  SignInServerError() ||
  SignInUnexpected() => SignInBroken(failure),
};
```

<!-- app-names: SignInFailure WrongCredentials NeedsSecondFactor AccountBlocked NeedsPasswordReset TryLater Offline SignInUnavailable SignInBroken -->
The 19 variants of `SignInException` are those above; every sign-in method
returns the same family, so a repository can share one mapping. Get the list
for your version with `list_api.py <auth package> --failures SignIn`.

**`SignInAlreadySignedIn`: sign out, then sign in again once.** The device
still holds a session, and nothing says it is the account whose credentials
were just typed: it may be another user of the device, or an account the
app thought was signed out. `restore` would bring back that old account and
silently ignore what the user typed. `signOut` ends the old session (a
session that is already gone counts as signed out), then the same sign-in
runs once more; a second `AlreadySignedIn` is a fault to report, not a loop.

- `signUp(email, password, {name, userId})` does **not** sign in. Optional
  `userId: Some(AuthUserId(...))`, otherwise a unique id.
- Password length 8..256 is checked before the request:
  `SignUpInvalidPassword`, `UpdateAuthUserInvalidPassword`,
  `ConfirmRecoveryInvalidPassword`.
- `signInWithEmailPassword({email, password, duration})` — `duration:
  Some(Duration(...))` asks for a shorter session than the project allows.
- The server does not tell a wrong password from an unknown email
  (`SignInInvalidCredentials`), nor a taken email from a taken id
  (`SignUpAlreadyExists`). With the default random id it means the email is
  taken: say that to the person.
- Sign-up, recovery requests and password changes are limited to about ten
  per hour per address: `…RateLimited`.
- `SignUpWeakPassword(problem)` / `UpdateAuthUserWeakPassword` /
  `ConfirmRecoveryWeakPassword`: `PasswordProblem.recentlyUsed`,
  `containsPersonalData`, `breached` — only when those checks are on in the
  project.

## Sign in with a code or a link

Two steps each. The first returns a challenge object that only its own second
step accepts, so ids and codes from different calls cannot be mixed. Keep the
challenge (the `Right` of the first step) in state until the user types the
code. In the snippets of this file, a variable named `challenge` passed to a
second step is that kept value.

```dart
// Email code (emailOtp)
final sent = await auth.sendSignInCode(email: email).run();
// Either<RequestSignInException, EmailSignInChallenge<AuthUserId>>
sent.match(showError, (challenge) => emit(CodeSent(challenge)));
// ... user types the code ...
await auth.signInWithEmailCode(challenge, code: code).run();

// SMS code (phoneOtp); phone in international format, '+' and up to 15 digits
final smsSent = await auth.sendPhoneSignInCode(phone: '+79991234567').run();
// Either<RequestSignInException, PhoneSignInChallenge<AuthUserId>>
await auth.signInWithPhoneCode(challenge, code: code).run();

// Magic link (magicUrl)
await auth.sendMagicLink(email: email, returnTo: Uri.parse(appLink)).run();
// Later, when the app is opened by the link:
if (AuthCallback.parse(incomingUri) case Some(value: final MagicLinkCallback callback)) {
  await auth.signInWithMagicLink(callback).run();
}
```

- **A code or link is sign-up too.** If the email/phone has no account, the
  server creates one when the code is requested, with `userId` if given. If
  it has one, the account keeps its own id whatever `userId` you pass.
- **Codes are redeemed by the token, not the account** (Appwrite 2.8, SDK
  `appwrite 29`). `EmailSignInChallenge`, `PhoneSignInChallenge` and
  `RecoveryChallenge` carry `tokenId`, not `userId`: the server no longer
  tells a client whether an email or phone has an account. A magic link
  carries `tokenId`; one sent by a server older than 2.8 does not, and then
  `MagicLinkCallback.tokenId` is the account id, which the server accepts in
  its place.
- `withPhrase: true` (email code, magic link) makes the email show a phrase,
  returned in `challenge.phrase` / `MagicLinkSent.phrase`; show it in the app
  so the user can tell a real email from a forged one.
- Signing in with a code or link verifies the email (or phone). One sign-in
  voids the other outstanding secrets of the account.
- Lifetimes: email code 15 min, link 1 h; code requests are limited to 10 per
  hour.
- A blocked account still gets the code; the block shows at sign-in:
  `SignInBlocked`.
- `returnTo`'s host must be a platform of the project, or the request is
  `RequestSignInRejected`. The client adds a query parameter `authAction`
  (`AuthCallback.actionParameter`) so `AuthCallback.parse` can tell a magic
  link (`MagicLinkCallback`) from verification (`EmailVerificationCallback`)
  and recovery (`RecoveryCallback`). `parse` returns `None` for any other URI.
- SMS needs an SMS provider on the server (`_APP_SMS_PROVIDER`), even for a
  project mock number: otherwise `RequestSignInSmsUnavailable`. Phone sign-in
  turned off: `RequestSignInMethodDisabled`. Bad number format:
  `RequestSignInRejected(message)`. Wrong or expired code: `SignInInvalidToken`.
- No mail server: `RequestSignInMailUnavailable`. Project user limit reached:
  `RequestSignInUserLimitReached`.

## Anonymous accounts

```dart
await auth.signInAnonymously().run();
// later: same id, becomes an ordinary account (needs emailPassword in methods)
await auth.updateEmail(email: email, password: newPassword).run();
```

An anonymous account has no name, email or phone. For it, `password` of
`updateEmail` is the password it gets, not the current one.

## OAuth in the browser

Needs `oauthBrowser: [...]` in the spec.

```dart
final result = await auth
    .signInWithOAuth(provider: AuthOAuthProvider.github, scopes: ['read:user'])
    .run();
```

The system browser opens the provider page (iOS: auth sheet, Android: Custom
Tabs); after the user returns, the client reads the account and announces
`SignedIn`. Setup the app needs:

- the provider turned on in the Appwrite console with its keys;
- the app added as a platform of the project (bundle id / package name).
  Without it every request gets 403 `general_unknown_origin`, which arrives
  as `…Unexpected` with the server text;
- Android: an activity for the scheme `appwrite-callback-<project id>` in the
  manifest (see Appwrite OAuth docs). iOS needs nothing.

| What happened | Result |
|---|---|
| User closed the browser | `SignInCancelled` |
| Provider off in the project | the server shows an error page; closing it gives `SignInCancelled` (indistinguishable) |
| Provider refused, errored or timed out | `SignInProviderFailed(message)` |
| Provider email equals a project account's email, provider verified it | signs in to that account (server merges by email; if the account's email was unverified, the server first revokes its password, sessions and other ways in) |
| Same email, provider did not verify it | `SignInRejected` |
| Someone signed in, provider account belongs to another account | `SignInAccountExists` |
| Someone signed in | provider is linked to the current account (new identity) |

Session from browser OAuth: `kind` is `SessionKind.other`, `provider` is the
provider name (`github`); the account gets an identity.

**Token instead of session: `createOAuthToken`.** Same browser flow, but no
session on this device and `state` does not change. Returns
`OAuthToken<AuthUserId>(userId, tokenId, secret)`; hand `tokenId` and
`secret` to your server, which trades them with `createSession(tokenId:,
secret:)` of its SDK, or trade them here with `signInWithCustomToken`. The secret lives 60 seconds. Return address: iOS,
Android, macOS — `appwrite-callback-<project id>://oauth`; Windows/Linux — a
free `localhost` port; web — the app's `auth.html` page (required by
`flutter_web_auth_2`), and the site must be a project platform. Errors are
the same `SignInException` variants as `signInWithOAuth`. The client opens
the browser itself because `Account.createOAuth2Token` of `appwrite 29.0.0`
does not return the token.

## Native sign-in: Google and Apple

Needs `oauthNative: [google, apple]`. The app gets the ID token itself with
the provider's plugin (Credential Manager / `google_sign_in`,
`sign_in_with_apple`); the package depends on none of them.

```dart
await auth.signInWithGoogle(idToken: idToken, nonce: Some(rawNonce)).run();

// Apple: nonce required; name only arrives on the first authorisation
await auth
    .signInWithApple(idToken: idToken, nonce: rawNonce, name: Some(fullName))
    .run();
```

- Native sign-in is a separate setting of each provider in the project,
  independent of browser OAuth. Off: `SignInProviderDisabled` (verified for
  both). The token must be issued for a client id the project knows; for
  Apple, the app's bundle id.
- An existing account with the token's email gets the session; a signed-in
  user gets the provider linked.
- Real Google/Apple tokens were not verified live; see «Не проверено» in the
  README.

## Native sign-in through the function: Yandex

Appwrite does not accept Yandex tokens. With
`oauthNative: [{yandex: {clientId: <Yandex OAuth app id>}}]` the generator
adds `signInWithYandex`, and `awgen deploy` puts the shared function
`appwrite-typed-auth` on the server (Node 22, scopes `users.read`,
`users.write`, `clientId` in its variables). It is not declared in the spec.

```bash
dart run bin/appwrite_typed_gen.dart deploy --spec <path>/appwrite_typed.yaml
```

```dart
// token from the Yandex SDK in the app, e.g. package yandex_login_sdk
await auth.signInWithYandex(token: token).run();
```

The client sends the token to the function, gets a one-time secret and trades
it for a session (`kind` is `SessionKind.token`).

- The key used for `deploy` needs `functions.read` and `functions.write`;
  re-running is safe. `awgen check` reports a missing, disabled or outdated
  function or a different `clientId`.
- `clientId` is required: the function refuses tokens issued for another app.
- Account lookup mirrors the server's own for Google/Apple: by link label,
  then by verified email (an unverified-email account first loses password,
  sessions, identities, MFA and phone), then by another provider's identity
  email, else a new account with the provider's email and name.
- The link is stored as a **label** `yandex<id>` (only a server key can set
  labels); the client sees it in `user.unknownLabels`. Yandex is not in
  `getIdentities`.
- Function logs record each step without tokens, secrets or full emails.
- Only Yandex is supported by the function; other providers: `customToken`.

| What happened | Result |
|---|---|
| Unknown token, or issued for another app | `SignInInvalidToken` |
| Linked account has no email, Yandex email taken by another account | `SignInAccountExists` |
| Account blocked | `SignInBlocked` |
| Function not deployed, or provider not in it | `SignInProviderDisabled` |
| Yandex did not answer, function crashed | `SignInProviderFailed(message)` |

## Custom tokens

Needs `customToken`. For providers Appwrite does not accept: the app signs in
with the provider's SDK, your server verifies it and issues a token with the
server API (`ProjectUsersClient.createUserToken`, server.md), the client
trades it by the token's `$id` (`AuthUserToken.tokenId`) and secret:

```dart
await auth.signInWithCustomToken(tokenId: tokenId, secret: secret).run();
```

The server also accepts the account id in place of `tokenId`, so tokens
handed over by code written before 2.8 still work.

Wrong secret: `SignInInvalidToken`. The generator does not make that server
part (except the Yandex function above).

## Passkeys

`passkey` in `methods` gives `signInWithPasskey`; `passkeys` in `features`
gives management. The WebAuthn ceremony is the app's job, passed as a
`PasskeyCeremony`:

```dart
typedef PasskeyCeremony =
    Future<Option<Map<String, dynamic>>> Function(Map<String, dynamic> publicKey);
```

It gets the server's `publicKey` options and returns the credential in
`PublicKeyCredential.toJSON()` form, or `None` if the user cancelled. Use
`create` when `publicKey` has `user` (adding), `get` otherwise (signing in).
On the web: `navigator.credentials`; on Android/iOS: a passkey plugin of the
app's choice.

```dart
await auth.addPasskey(ceremony: ceremony, name: const Some('Phone')).run();
await auth.getPasskeys().run(); // List<AuthPasskey>: id, name, createdAt, lastUsedAt
await auth.renamePasskey(passkeyId: id, name: 'Laptop').run(); // up to 128 chars
await auth.removePasskey(passkeyId: id).run();

await auth.signInWithPasskey(ceremony: ceremony).run();
```

- Sign-in asks for no email or id; the server returns a one-minute token that
  is traded for a session at once. The session counts as passing MFA.
- Adding and removing need a fresh session (created or MFA-passed within 10
  minutes): otherwise `PasskeyReauthenticationRequired` — sign in again and
  retry. At most 10 passkeys per account. Unfinished registrations are not
  listed.
- The project must have a passkey policy with the app's domain (relying
  party) registered as a web platform; otherwise 501 before the ceremony.

| What happened | Failure |
|---|---|
| User cancelled the ceremony | `PasskeyCancelled`, `SignInCancelled` |
| Passkeys not set up in the project | `PasskeyDisabled`, `SignInMethodDisabled` |
| Session older than 10 minutes | `PasskeyReauthenticationRequired` |
| No such passkey | `PasskeyNotFound` |
| Key already registered | `PasskeyAlreadyExists` |
| 10 passkeys already | `PasskeyLimitReached` |
| Server rejected the credential | `PasskeyInvalid(message)`, `SignInInvalidToken` |
| Account blocked | `SignInBlocked` |
| Nobody signed in | `PasskeyNotSignedIn` |

## Second factor (MFA)

Needs `mfa` in features. With MFA on, sign-in is two steps; the server makes
the session but refuses everything else until a challenge is confirmed.

```dart
final result = await auth
    .signInWithEmailPassword(email: email, password: password)
    .run();
// Left(SignInMfaRequired({MfaFactor.totp, MfaFactor.recoveryCode}))
// state is MfaRequired with the same factors

final started = await auth.startMfaChallenge(factor: MfaFactor.totp).run();
// Either<StartMfaChallengeException, MfaChallenge>; keep the Right as `challenge`
// ... user types the code ...
await auth.confirmMfaChallenge(challenge, code: code).run(); // SignedIn
```

- Every sign-in method returns `SignInMfaRequired(factors)` and sets
  `MfaRequired(factors)`; `restore` returns `GetAuthUserMfaRequired(factors)`.
  The client makes the second request that reveals this itself.
- Factors (`MfaFactor`): `totp` (authenticator app), `email` and `phone`
  (server sends a code to the verified address), `recoveryCode`.
  `startMfaChallenge` sends a code only for `email`/`phone`.
- `getMfaFactors()` works in the `MfaRequired` state too.
- While MFA is pending, `signOut` works. Other calls fail: some with their
  `…MfaRequired` variant (`GetIdentitiesMfaRequired`, `CreateJwtMfaRequired`,
  `GetSessionMfaRequired`, `PushTargetMfaRequired`, ...), others with
  `…NotSignedIn` (`UpdateAuthUserNotSignedIn`, `GetSessionsNotSignedIn`,
  `SignOutNotSignedIn` for `signOutEverywhere`). The state is not changed by
  them.

Setting up, for a signed-in user:

```dart
final setup = await auth.addMfaAuthenticator().run();
// MfaAuthenticatorSetup: secret (type by hand), uri (otpauth://, show as QR)
await auth.confirmMfaAuthenticator(code: code).run();
final codes = await auth.createMfaRecoveryCodes().run(); // List<String>, show once
await auth.enableMfa().run();
```

- `addMfaAuthenticator` again replaces the secret; the authenticator counts
  only after `confirmMfaAuthenticator`.
- An authenticator code works once: the code that just confirmed the
  authenticator is refused for a challenge; wait 30 s for the next.
- `getMfaRecoveryCodes`, `regenerateMfaRecoveryCodes` and
  `removeMfaAuthenticator` need a challenge passed in this session:
  otherwise `MfaRecoveryCodesChallengeRequired` /
  `MfaAuthenticatorChallengeRequired`. Run `startMfaChallenge` +
  `confirmMfaChallenge` first.
- `enableMfa` succeeds even with no factor: add one first, or the user is
  locked out.
- `enableMfa` and `disableMfa` return `UpdateAuthUserException`.

| What happened | Result |
|---|---|
| Wrong, used or expired code | `ConfirmMfaChallengeInvalidCode`, `MfaAuthenticatorInvalidCode` |
| Factor `phone`, account has no phone | `StartMfaChallengeNoPhone` |
| Factor `email`, email not verified | `StartMfaChallengeEmailNotVerified` |
| No mail / SMS on the server | `StartMfaChallengeMailUnavailable`, `StartMfaChallengeSmsUnavailable` |
| Recovery codes already exist | `MfaRecoveryCodesAlreadyExist` |
| Fresh second factor needed | `MfaRecoveryCodesChallengeRequired`, `MfaAuthenticatorChallengeRequired` |
| No authenticator on the account | `MfaAuthenticatorNotFound` |
| Removing the last verified factor while MFA is on (Appwrite 2.8+): call `disableMfa` first | `MfaAuthenticatorLastFactor` |

A recovery code signs in on Appwrite 2.8.0 (verified live). Server 2.7.3
refused even fresh codes (`ConfirmMfaChallengeInvalidCode`).

## Sign out and sessions

| Method | Returns | State |
|---|---|---|
| `signOut()` | `Unit`; an already ended session is a success | `SignedOut` |
| `signOutEverywhere()` | `Unit`; ended session gives `SignOutNotSignedIn` (other sessions stay) | `SignedOut` |
| `signOutOtherSessions()` | `int`, how many ended | unchanged |
| `endSession(sessionId: SessionId)` | `Unit`, ends another session | unchanged |
| `getSessions()` | `List<AuthUserSession>` on all devices | unchanged |
| `getSession({sessionId})` | one session; current when `None` | unchanged |
| `refreshSession({sessionId})` | refreshed session; for OAuth sessions, a fresh provider token | unchanged |

- `signOutOtherSessions` ends sessions one by one; on a failure the earlier
  ones are ended already, calling again ends the rest.
- Remove the push target before `signOut` (see below), or the device keeps
  getting the account's pushes.
- `AuthUserSession` (`AccountSession<AuthUserId, Browser>`): `id`
  (`SessionId`), `userId`, `kind` (`SessionKind.emailPassword`, `anonymous`,
  `magicUrl`, `phone`, `token`, `other`), `provider` (raw server name),
  `isCurrent`, `createdAt`, `expiresAt`, `factors` (`Set<String>`),
  `clientName`, `osName`, `deviceName` (`Option<String>`), `countryCode`
  (`Option<CountryCode>`), `browser` (`Option<Browser>`), `ip`. An email-code
  session has `kind: token` and `email` in `factors`.
- `GetSessionNotFound`, `RefreshSessionNotFound`, `SignOutNotFound` for an
  unknown session id. `refreshSession` is rate-limited by the server;
  provider errors give `RefreshSessionProviderFailed(message)`.

### Several accounts on one device (`accountSwitching`, Appwrite 2.8+)

```dart
await auth.openDevice().run();   // on every app start; returns the open one
// every sign-in from now on joins the device
final device = (await auth.getDevice().run()).getOrElse((_) => throw ...);
// device.sessions: one AuthUserSession per account, with userName, isCurrent
await auth.switchAccount(sessionId: device.sessions.first.id).run();
```

| Method | Effect | State |
|---|---|---|
| `openDevice()` | `AuthUserDevice`; safe to repeat | unchanged |
| `getDevice()` | `AuthUserDevice`: `id`, `expiresAt`, `activeSessionId` (`Option`), `sessions`, `active`; `GetDeviceNotFound` before `openDevice` | unchanged |
| `switchAccount(sessionId:)` | the account of that session becomes current | `SignedIn`, or `MfaRequired` |
| `signOut()` | ends the current account only; the others stay on the device with no active one | `SignedOut` |
| `signOutOnDevice()` | signs out every account and closes the device; without a device = `signOut()` | `SignedOut` |

- Signing in again as an account the device holds replaces its session.
- The device lives in the SDK's cookie, as long as its newest session.
- Switching rotates the chosen session's secret.
- `SwitchAccountSessionNotFound`: the device does not hold that session;
  `SwitchAccountDeviceNotFound`: no device. `AuthUserSession.userName`
  (`Option<String>`) is filled on device sessions.

## Change the account

All return `TaskEither<UpdateAuthUserException, AuthUser>` and announce the
new account as `SignedIn` (except `updatePassword`, which also announces it).

```dart
await auth.updateName(name: 'Anna').run();
await auth.updateEmail(email: newEmail, password: currentPassword).run();
await auth
    .updatePassword(newPassword: next, currentPassword: current)
    .run();
await auth.updatePhone(phone: '+79991234567', password: currentPassword).run();
await auth.updatePrefs((prefs) => prefs.copyWith(onboarded: true)).run();
```

| What happened | Result |
|---|---|
| Wrong current password | `UpdateAuthUserWrongPassword` |
| Email or phone taken by another account | `UpdateAuthUserAlreadyExists` |
| New password not 8..256 | `UpdateAuthUserInvalidPassword` (no request) |
| Password policy | `UpdateAuthUserWeakPassword(problem)` |
| Bad format (phone not international, ...) | `UpdateAuthUserRejected(message)` |
| Nobody signed in | `UpdateAuthUserNotSignedIn` |
| Blocked | `UpdateAuthUserBlocked`, state `SignedOut` |

`updatePhone` (feature `phoneVerification`) needs a current password, so only
an account with a password can change its phone. The new phone is
unverified; verify it:

```dart
final sent = await auth.sendPhoneVerificationCode().run(); // keep the Right
await auth.confirmPhoneVerificationCode(challenge, code: code).run();
// state: SignedIn with isPhoneVerified: true
```

Failures: `RequestPhoneVerificationNoPhone` (set one first),
`RequestPhoneVerificationAlreadyVerified`,
`RequestPhoneVerificationSmsUnavailable`, `RequestPhoneVerificationNotSignedIn`,
`ConfirmPhoneVerificationInvalidToken`.

## Prefs and labels

**The account model** `AuthUser` (`AuthAccount<AuthUserId, AuthPrefs,
AuthLabel>`): `id`, `name`, `email`, `phone` (`Option<String>`; the server's
empty string becomes `None`), `isEmailVerified`, `isPhoneVerified`, `hasMfa`,
`isActive`, `canImpersonate`, `labels` (`Set<AuthLabel>`), `unknownLabels`
(`Set<String>`), `prefs` (`AuthPrefs`), `targets` (+ `emailTargets`,
`smsTargets`, `pushTargets`), `registeredAt`, `unknownValues`.

**Prefs.** A pref with `default` is a plain field; without it, `Option`. An
`enum` pref is `EnumValue<AuthTheme>`: `KnownValue(AuthTheme.dark)` or
`UnknownValue(raw)` for a value set by a newer build, which goes back to the
server unchanged.

```dart
final theme = switch (user.prefs.theme) {
  KnownValue(:final value) => value,
  UnknownValue() => AuthTheme.light,
};

await auth.updatePrefs(
  (prefs) => prefs.copyWith(
    theme: const KnownValue(AuthTheme.dark),
    locale: const Some('ru'),
  ),
).run();
```

`updatePrefs` takes a change, not new prefs, because the server replaces the
whole object: it reads fresh prefs, applies the function and writes only the
keys it changed.

| On the server | What `updatePrefs` does |
|---|---|
| A key this build does not know | kept |
| A pref another device changed meanwhile | kept (not rolled back) |
| A pref with `default` nobody set | not written |
| A pref the function set to `None` | key removed; if it was the last key, it stays with `null` (server refuses `{}`) |
| Function changed nothing | no write |

Two requests per call; concurrent calls from this client run one after
another. Two devices writing at the same moment can still overwrite each
other.

Evolving prefs: adding a pref is safe (old accounts read the default or
`None`, old builds leave it alone). Never change the type of an existing pref:
builds expecting the old type fail to decode the account (`…MalformedUser`).
Add a new pref with another name instead.

**Labels.** Read-only on the client; only a server key sets them
(`ProjectUsersClient`, see server.md). A label not in the spec does not break
decoding and goes to `unknownLabels`.

```dart
final isAdmin = user.labels.contains(AuthLabel.admin);
```

Hiding a screen by label is UI only: the server must enforce access through
the permissions of the tables, buckets and functions (see tables.md).

## Email verification and password recovery

Features `emailVerification` and `passwordRecovery`; each by code or by link.

```dart
// Recovery by code (no sign-in needed)
final sent = await auth.sendRecoveryCode(email: email).run(); // keep the Right
await auth
    .confirmRecoveryCode(challenge, code: code, newPassword: newPassword)
    .run();

// By link: send, then parse the URI the app is opened with
await auth.sendRecoveryLink(email: email, returnTo: Uri.parse(appLink)).run();
await auth.sendEmailVerificationLink(returnTo: Uri.parse(appLink)).run();

switch (AuthCallback.parse(incomingUri)) {
  case Some(value: final RecoveryCallback callback):
    await auth.confirmRecovery(callback, newPassword: newPassword).run();
  case Some(value: final EmailVerificationCallback callback):
    await auth.confirmEmailVerification(callback).run();
  case Some(value: final MagicLinkCallback callback):
    await auth.signInWithMagicLink(callback).run();
  case None():
    break; // not an auth link
}

// A site read the link and handed over only its userId and secret
// (also EmailVerificationCallback; never build a URI just to parse it)
final callback = RecoveryCallback(userId: userId, secret: secret);
await auth.confirmRecovery(callback, newPassword: newPassword).run();

// Verification by code (signed-in user)
final verify = await auth.sendEmailVerificationCode().run(); // keep the Right
await auth.confirmEmailVerificationCode(challenge, code: code).run();
```

| Method | Who | Returns |
|---|---|---|
| `sendEmailVerificationCode({withPhrase})` | signed in | `EmailVerificationChallenge<AuthUserId>` |
| `confirmEmailVerificationCode(challenge, code:)` | signed in | `Unit`; re-reads and announces the account |
| `sendEmailVerificationLink(returnTo:)` | signed in | `DateTime` the link expires |
| `confirmEmailVerification(callback)` | anyone | `Unit`; announces the account if signed in |
| `sendRecoveryCode(email:, withPhrase:)` | anyone | `RecoveryChallenge<AuthUserId>` |
| `confirmRecoveryCode(challenge, code:, newPassword:)` | anyone | `Unit` |
| `sendRecoveryLink(email:, returnTo:)` | anyone | `DateTime` |
| `confirmRecovery(callback, newPassword:)` | anyone | `Unit` |

- After recovery nobody is signed in: sign in separately.
- Recovery for an unknown email answers exactly as for a known one (no
  account enumeration); confirming then gives `ConfirmRecoveryInvalidToken`.
- `returnTo` host must be a project platform, else `…Rejected`.
- Code 15 min, link 1 h. Secrets are not in `toString`.
- Failures: `RequestEmailVerificationAlreadyVerified`,
  `RequestEmailVerificationMailUnavailable`, `…NotSignedIn`;
  `ConfirmEmailVerificationInvalidToken`; `RequestRecoveryMailUnavailable`;
  `ConfirmRecoveryInvalidToken`, `ConfirmRecoveryInvalidPassword`,
  `ConfirmRecoveryWeakPassword`; all have `…RateLimited`, `…Rejected`.

## JWT

Feature `jwt`. A short token for your backend or a function, where the server
SDK uses it with `setJWT` to act as the user (`AppwriteServer.asUser` and
`CallerAccountClient` in [server.md](server.md) / functions.md).

```dart
final jwt = await auth.createJwt().run(); // AuthUserJwt: value, userId, sessionId, expiresAt
await auth.createJwt(lifetime: const Some(Duration(minutes: 5))).run();
```

- Default 15 min, at most `AccountAuth.maximumJwtLifetime` (1 h); out of
  range (≤ 0 or > 1 h) gives `CreateJwtInvalidLifetime` before any request.
- `userId`, `sessionId`, `expiresAt` are read from the token itself;
  unreadable token: `CreateJwtMalformed`.
- The token dies with its session (sign-out), whatever `expiresAt` says. Make
  a new one per request batch rather than caching for long.
- Failures: `CreateJwtNotSignedIn`, `CreateJwtMfaRequired`, `CreateJwtBlocked`.

## Identities

Feature `identities`: the OAuth provider accounts linked to this account.

```dart
final identities = await auth.getIdentities().run();
// List<AuthUserIdentity>: id (IdentityId), provider ('github'), providerUid,
// providerEmail, accessToken, accessTokenExpiresAt, refreshToken, linkedAt, updatedAt
await auth.removeIdentity(identityId: identity.id).run();
```

- `accessToken` calls the provider API on the user's behalf; the server
  refreshes it at every provider sign-in (and `refreshSession`). Tokens are
  not in `toString`.
- Linking is only by signing in through the provider while signed in
  (`signInWithOAuth`, `signInWithGoogle`, `signInWithApple`); there is no
  "link" method.
- The server unlinks even the last way in; an account without password and
  identities can then only sign in by email/phone code or link. Check before
  offering "unlink".
- Yandex via the function is a label, not an identity.
- Failures: `GetIdentitiesNotSignedIn`, `RemoveIdentityNotSignedIn`,
  `RemoveIdentityNotFound`, `…MfaRequired`, `…Blocked`.

## User photo

Always present. The server picks the picture: own uploaded photo, then the
OAuth provider's photo (GitHub, Google, Yandex and ~30 others; not Apple,
Microsoft), Gravatar, Libravatar, initials, placeholder. There is always one.

```dart
// Direct link: no request, no session; works for any user id
final url = auth.photoUrl(userId: user.id, photo: UserPhoto.square(96));
Image.network(url.toString());

// Bytes of the signed-in user (or a guest placeholder)
final bytes = await auth.getPhoto().run(); // Either<GetUserPhotoException, Uint8List>

// Another user, own format
await auth
    .getPhoto(
      userId: Some(authorId),
      photo: const UserPhoto(width: Some(64), output: Some(PhotoFormat.webp)),
    )
    .run();

// Own photo (signed in): PNG, JPEG or WebP up to maximumPhotoBytes (5 MiB)
await auth.updatePhoto(file: InputFile.fromPath(path: picked.path)).run();
await auth.deletePhoto().run();
```

- `UserPhoto`: `width`, `height` (0..`UserPhoto.maximumSize` = 2000, server
  default 256), `quality` (0..100), `output` (`PhotoFormat.png/jpg/webp`),
  `rating` (`PhotoRating.g/pg/r/x`, Gravatar limit).
- Photos are public by user id and not cacheable (server forbids caching):
  every `Image.network` load is a request; cache in the app if needed.
- After `deletePhoto` the photo is a grey placeholder, not the initials or
  provider photo, until a new one is uploaded.
- `updatePhoto` has `onProgress: Some((UploadProgress p) => ...)` and no
  timeout.

| What happened | Result |
|---|---|
| Unknown user id | `GetUserPhotoNotFound` |
| Size > 2000 or other bad parameter | `GetUserPhotoRejected(message)` |
| Guest without `userId` | placeholder, not a failure |
| File > 5 MiB | `UpdatePhotoTooLarge` (no request when the bytes are in memory) |
| Not an image (by extension or content) | `UpdatePhotoUnsupportedType` |
| Nobody signed in | `UpdatePhotoNotSignedIn`, `DeletePhotoNotSignedIn` |

## Deactivation, push targets, watching the account

**Deactivation** (always present):

```dart
await auth.deactivateAccount().run(); // state: SignedOut
```

The account is blocked: no sign-in (`SignInBlocked`), sessions stop, data
stays. The user cannot undo it, and a client cannot delete an account at all;
only a server key unblocks or deletes (`ProjectUsersClient`, server.md). If a
store requires in-app account deletion, call a function that deletes with the
key.

**Push targets** (feature `push`):

```dart
// token from firebase_messaging (FCM) or APNs; the client does not obtain it
final target = await auth.registerPushTarget(token: token).run();
await auth.updatePushTarget(targetId: pushTarget.id, token: newToken).run();
await auth.removePushTarget(targetId: pushTarget.id).run(); // before signOut
```

- Registering a token the account has already returns the existing target.
  Optional `providerId: Some(...)` (not validated by the server) and
  `targetId: Some(PushTargetId(...))`.
- Targets are in `user.pushTargets` (`AuthPushTarget`: `id`, `token`,
  `isExpired`, `providerId`); find yours by token if you did not keep the id.
  The account is re-read after each call.
- Topic subscriptions are the messaging client: [messaging.md](messaging.md).
- Failures: `PushTargetAlreadyExists` (id taken), `PushTargetNotFound`,
  `PushTargetNotSignedIn`.

**Watching the account** (feature `watch`; constructor needs `realtime`):

```dart
final watching = auth.watchAccount().listen(reportProblem); // Stream<WatchException>
await watching.cancel();
```

| Happened elsewhere | `state` |
|---|---|
| This session or all sessions ended | `SignedOut` |
| Account blocked | `SignedOut` |
| Name, email, prefs, labels changed | `SignedIn` with the new account |
| Another session ended | unchanged |

- The stream carries only problems; news goes to `auth.state`. No listener,
  no subscription, no connection. Sign-in and sign-out while listening are
  handled.
- Every event only triggers one `account.get()` (at most two per burst,
  usually none for the client's own changes); the server is also asked once
  when watching starts.
- `WatchNoConnection` — the Realtime connection dropped; after it comes back
  the account is asked again (events during the gap are not replayed).
  `WatchReadFailed(cause)` — that read failed (no network, timeout, 5xx, rate
  limit); retried only on the next event or reconnect. `WatchMalformed`,
  `WatchUnexpected` otherwise.
- **Pitfall:** one `Realtime` shares one connection, and the server binds it
  to whoever opened it. If the app already listened to anything as a guest,
  account events after sign-in will not arrive on that connection: give
  `AuthClient` its own `Realtime(client)`.
- Most apps do not need it: the next account call reveals an ended session.

**Team invitations** (when the package declares `teams`):
`auth.acceptTeamInvitation(TeamInvitation.parse(...))` accepts and signs in as
the invited account; see [teams.md](teams.md).

## Failures and what to do

Each operation family has its own sealed exception; match exhaustively. Every
family also has `…NoConnection`, `…TimedOut`, `…ServerError(statusCode)`,
`…Unexpected(error, stackTrace)` and usually `…RateLimited`; they implement
`NoConnectionFailure`, `TimedOutFailure`, `ServerErrorFailure`,
`UnexpectedFailure`, `RateLimitedFailure` for shared handling (errors.md).
`…Rejected(Option<String> message)` carries the server text of a 400.

| Exception | Specific variants |
|---|---|
| `GetAuthUserException` (`restore`) | `MfaRequired(factors)`, `Blocked`, `MalformedUser` |
| `SignUpException` | `AlreadyExists`, `InvalidPassword`, `WeakPassword(problem)`, `MethodDisabled`, `UserLimitReached`, `MalformedUser`, `Rejected` |
| `SignInException` | `InvalidCredentials`, `InvalidToken`, `Blocked`, `AlreadySignedIn`, `MfaRequired(factors)`, `PasswordResetRequired`, `MethodDisabled`, `UserLimitReached`, `ProviderDisabled`, `Cancelled`, `ProviderFailed(message)`, `AccountExists`, `MalformedUser`, `Rejected` |
| `RequestSignInException` | `MailUnavailable`, `SmsUnavailable`, `MethodDisabled`, `UserLimitReached`, `Rejected` |
| `SignOutException` | `Blocked`, `NotFound`, `NotSignedIn` |
| `GetSessionsException` | `Blocked`, `MalformedSession`, `NotSignedIn` |
| `GetSessionException` / `RefreshSessionException` | `Blocked`, `Malformed`, `MfaRequired`, `NotFound`, `NotSignedIn`; refresh also `ProviderFailed`, `Rejected` |
| `UpdateAuthUserException` | `WrongPassword`, `Blocked`, `AlreadyExists`, `InvalidPassword`, `WeakPassword`, `MalformedUser`, `NotSignedIn`, `Rejected` |
| `RequestEmailVerificationException` | `AlreadyVerified`, `Blocked`, `MailUnavailable`, `NotSignedIn`, `Rejected` |
| `ConfirmEmailVerificationException` | `InvalidToken`, `Rejected` |
| `RequestRecoveryException` | `MailUnavailable`, `Rejected` |
| `ConfirmRecoveryException` | `InvalidToken`, `InvalidPassword`, `WeakPassword`, `Rejected` |
| `RequestPhoneVerificationException` | `NoPhone`, `AlreadyVerified`, `SmsUnavailable`, `Blocked`, `NotSignedIn`, `Rejected` |
| `ConfirmPhoneVerificationException` | `InvalidToken`, `Rejected` |
| `GetMfaFactorsException` | `NotSignedIn` |
| `StartMfaChallengeException` | `NoPhone`, `EmailNotVerified`, `MailUnavailable`, `SmsUnavailable`, `NotSignedIn`, `Rejected` |
| `ConfirmMfaChallengeException` | `InvalidCode`, `MalformedUser`, `NotSignedIn`, `Rejected` |
| `MfaAuthenticatorException` | `InvalidCode`, `NotFound`, `LastFactor`, `ChallengeRequired`, `MfaRequired`, `NotSignedIn`, `Rejected` |
| `MfaRecoveryCodesException` | `AlreadyExist`, `ChallengeRequired`, `MfaRequired`, `NotSignedIn` |
| `PasskeyException` | `Cancelled`, `Disabled`, `ReauthenticationRequired`, `NotFound`, `AlreadyExists`, `LimitReached`, `Invalid`, `MfaRequired`, `Malformed`, `NotSignedIn`, `Rejected` |
| `GetIdentitiesException` / `RemoveIdentityException` | `Blocked`, `MfaRequired`, `NotSignedIn`; get `MalformedIdentity`; remove `NotFound` |
| `CreateJwtException` | `InvalidLifetime`, `Malformed`, `MfaRequired`, `Blocked`, `NotSignedIn` |
| `DeactivateAccountException` | `Blocked`, `MfaRequired`, `NotSignedIn` |
| `PushTargetException` | `AlreadyExists`, `NotFound`, `Blocked`, `MfaRequired`, `Malformed`, `NotSignedIn`, `Rejected` |
| `GetUserPhotoException` | `NotFound`, `Forbidden`, `Rejected` |
| `UpdatePhotoException` / `DeletePhotoException` | update `TooLarge`, `UnsupportedType`; both `NotSignedIn`, `Blocked`, `Rejected` |

What to do:

- `…NotSignedIn` — the session is gone; `state` already moved to `SignedOut`
  when the server said so. Route to sign-in; do not retry.
- `…Blocked` — tell the user the account is blocked; state is `SignedOut`.
- `…MfaRequired` / `SignInMfaRequired(factors)` — go to the second-factor
  screen; `state` is `MfaRequired`.
- `SignInAlreadySignedIn` — a session exists on this device, possibly of
  another account: `signOut`, then repeat the sign-in once (see "Sign up and
  sign in with email and password"). `restore` would keep the old account,
  not the one whose credentials were typed.
- `SignInPasswordResetRequired` — start recovery.
- `…MethodDisabled`, `SignInProviderDisabled`, `…MailUnavailable`,
  `…SmsUnavailable`, `PasskeyDisabled` — project/server configuration; hide
  the option, report to developers.
- `…UserLimitReached` — the project's user cap is hit (also for anonymous,
  browser OAuth and Google/Apple sign-ins that would create an account; not
  for the Yandex function, which creates with a key).
- `SignInCancelled`, `PasskeyCancelled` — user backed out; show nothing.
- `…RateLimited` — back off; tell the user to wait.
- `…NoConnection` — offline; nothing says whether a write got through.
  `…TimedOut` — a write probably reached the server; re-read before retrying.
- `…Malformed…` — the account did not decode (often a pref type changed in
  the spec): a bug to report, carries a `MappingFailure`.
- `…Unexpected` with 403 `general_unknown_origin` — the app is not a platform
  of the project.

Server error types behind the variants, verified on 2.8.0 unless noted:
`user_invalid_credentials` → `InvalidCredentials` / `WrongPassword`;
`user_blocked` → `Blocked`; `user_already_exists`, `user_email_already_exists`
→ `AlreadyExists`; `user_session_already_exists` → `AlreadySignedIn`;
`user_invalid_token` and (on confirms) `user_not_found` → `InvalidToken`;
`general_unauthorized_scope` → `None` in `restore`, success in `signOut`,
`NotSignedIn` elsewhere; `general_rate_limit_exceeded` → `RateLimited`;
`general_argument_invalid` → `Rejected`; `user_count_exceeded` →
`UserLimitReached`; not verified: `user_password_reset_required`,
`user_auth_method_unsupported`, `general_smtp_disabled`, the `password_*`
types, and `user_oauth2_*` / `user_missing_id` → `SignInProviderFailed`.

## Tests

- `package:<package>/testing.dart` has `fakeAuthUser({id, name, email, ...,
  labels, prefs, targets})`: every field filled, override only what the test
  is about.
- `InMemoryAuthStore` for store behaviour.
- Live tests run against a real server only with `APPWRITE_API_KEY`; see
  [testing.md](testing.md).

## On the server

The client account API (`AuthClient`) is Flutter-only. In a package with
`target: server` (dart_appwrite), declare `users:` (same `labels` and `prefs`
shape as `auth`) to get:

- `ProjectUsersClient` — manage every user with the API key: `getUser`,
  `getUsers`, `createUser`, `blockUser`/`unblockUser`, `deleteUser`,
  `updateLabels`, `updatePrefs`, `setEmailVerified`, sessions,
  `createUserToken` (the secret for `signInWithCustomToken`),
  `createUserJwt`, MFA of a user, and more.
- `CallerAccountClient` — the account of the user who called a function, by
  their JWT (`AppwriteServer.asUser`), acting with that user's rights. It
  returns the same `AuthUser` type.

`auth:` itself is a client section; `users:` is refused in a package without
`target: server`. See [server.md](server.md) and [functions.md](functions.md).

## Not supported / limits

- Deleting an account from the client: not possible; `deactivateAccount`
  blocks it. Delete with a key in a function (server.md).
- Setting labels from the client: not possible; server key only.
- Linking a provider explicitly: no method; sign in through the provider
  while signed in.
- Native sign-in for providers other than Google, Apple and (via function)
  Yandex: use `customToken` with your own server.
- LDAP sign-in: not done; self-hosted Appwrite 2.8 does not serve it.
- Changing one pref atomically: the server replaces the object; concurrent
  writes from two devices can overwrite each other.
- Changing a pref's type: not supported; add a new pref.
- `createOAuth2Token` of the SDK: not used (broken in `appwrite 29.0.0`); use
  `createOAuthToken`.
- `watchAccount` on a `Realtime` connection opened before sign-in does not
  get account events; give the client its own `Realtime`.
- Not verified live: browser OAuth on Android, real Google/Apple tokens,
  `SignInProviderFailed`/`SignInAccountExists` from real providers, `email`
  and `phone` MFA factors, passkey ceremonies, `refreshSession`.

## See also

- [spec.md](spec.md) — the whole spec file, `packages`, `target`.
- [cli.md](cli.md) — `generate`, `check`, `deploy` (the Yandex function).
- [teams.md](teams.md) — `teams:`, `TeamsClient`, `acceptTeamInvitation`, `getMemberships`.
- [messaging.md](messaging.md) — topics and `PushData` for push targets.
- [realtime.md](realtime.md) — `Realtime` connections shared by streams.
- [server.md](server.md) — `ProjectUsersClient`, `CallerAccountClient`, `AppwriteServer.asUser`.
- [functions.md](functions.md) — passing a JWT to a function, the caller's account.
- [errors.md](errors.md) — shared failure markers, timeouts, retries, observers.
- [tables.md](tables.md) — permissions by label and user.
- [testing.md](testing.md) — fakes and live tests.
- README sections «Авторизация», «Проверка на сервере».

<!-- app-names: CodeSent PrefName PrefsAuthStore SharedPreferences Wrong getString setString -->
