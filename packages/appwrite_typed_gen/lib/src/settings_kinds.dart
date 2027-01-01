import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/monitor_rule.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/settings_spec.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';

/// What a field of the settings holds.
enum SettingType {
  /// Text.
  text,

  /// A whole number.
  integer,

  /// `true` or `false`.
  boolean,

  /// A list of text, in no order.
  texts,

  /// Any JSON.
  json,
}

/// A field of something the settings describe, named as the server names it.
final class SettingField {
  /// Creates a [SettingField].
  const SettingField(
    this.name,
    this.type, {
    this.isSecret = false,
    this.isNeeded = false,
    this.isQuiet = false,
    this.allowed,
  });

  /// The name, in the spec and in a request.
  final String name;

  /// What it holds.
  final SettingType type;

  /// Whether the server takes it and never gives it back. Such a field is
  /// read from a variable alone, and is not compared.
  final bool isSecret;

  /// Whether the server makes nothing without it.
  final bool isNeeded;

  /// Whether the value is too long to be shown.
  final bool isQuiet;

  /// The values it may have, or null for any.
  final List<String>? allowed;
}

/// A request that changes the server.
final class SettingRequest {
  /// Creates a [SettingRequest].
  const SettingRequest(this.method, this.path, [this.body = const {}]);

  /// `POST`, `PUT`, `PATCH` or `DELETE`.
  final String method;

  /// The path, without the one of the API.
  final String path;

  /// What is sent. May hold secrets: never printed.
  final Map<String, dynamic> body;

  /// Sends it to [api].
  Future<void> send(AppwriteApi api) => switch (method) {
    'POST' => api.post(path, body),
    'PUT' => api.put(path, body),
    'PATCH' => api.patch(path, body),
    _ => api.delete(path),
  };
}

/// Something a server has, the way a [SettingsSection] describes it.
final class ServerSetting {
  /// Creates a [ServerSetting].
  const ServerSetting(this.id, this.values, {this.serverId = '', this.kind});

  /// What the spec tells it by.
  final String id;

  /// The id the server tells it by.
  final String serverId;

  /// Which of the kinds of its section it is, where there are several.
  final String? kind;

  /// The values, by the name of the field.
  final Map<String, dynamic> values;
}

/// Reads the answers of one server, each once.
final class SettingsReader {
  /// Creates a [SettingsReader].
  SettingsReader(this.api);

  /// The server.
  final AppwriteApi api;

  Future<Map<String, dynamic>>? _project;
  final _lists = <String, Future<List<Map<String, dynamic>>>>{};

  /// The project itself.
  Future<Map<String, dynamic>> project() => _project ??= api.get('/project');

  /// Every item of the list at [path], held under [key].
  Future<List<Map<String, dynamic>>> all(String path, String key) =>
      _lists[path] ??= api.all(path, key);
}

typedef _Fields = Map<String, SettingField>;
typedef _Json = Map<String, dynamic>;

_Fields _fields(List<SettingField> fields) => {
  for (final field in fields) field.name: field,
};

const _enabled = SettingField('enabled', SettingType.boolean);

SettingField _text(String name, {bool isNeeded = false}) =>
    SettingField(name, SettingType.text, isNeeded: isNeeded);

SettingField _secret(String name, {bool isNeeded = false}) => SettingField(
  name,
  SettingType.text,
  isSecret: true,
  isNeeded: isNeeded,
);

SettingField _integer(String name, {bool isNeeded = false}) =>
    SettingField(name, SettingType.integer, isNeeded: isNeeded);

SettingField _flag(String name) => SettingField(name, SettingType.boolean);

/// A section of the settings: how it is written and how a server has it.
abstract base class SettingsSection {
  /// Creates a [SettingsSection].
  const SettingsSection(this.name);

  /// The name, such as `auth.policies`.
  final String name;

  /// Whether the section is one thing and not several.
  bool get isSingle => false;

  /// The one field the whole section is the value of, if it is so.
  String? get bareField => null;

  /// Whether the section is a list of things and not a mapping.
  bool get isListed => false;

  /// Whether the things are two levels deep, as `verification` / `en`.
  bool get isNested => false;

  /// Whether the whole section may be written for each environment.
  bool get isSplit => false;

  /// Whether a written section says all there is, so that what the server
  /// has besides goes with `--allow-delete`.
  bool get isComplete => false;

  /// The fields of each kind, when `type` tells several apart.
  Map<String, Map<String, SettingField>>? get kinds => null;

  /// The fields of [id], which is of [kind].
  Map<String, SettingField> fieldsOf(String id, String? kind);

  /// The field a bare value in place of a mapping is for.
  String? shortField(String id) => null;

  /// The ids there are, when the server has a fixed set of them.
  Iterable<String>? get known => null;

  /// How a message names [id].
  String placeOf(String id) => id.isEmpty ? name : '$name.$id';

  /// Fails when [id] cannot be here.
  void checkId(SpecText id) {
    final known = this.known;
    if (known == null || known.contains(id.value)) return;
    throw GenerationException(
      'Settings, `$name`: there is no `$id`. Known: ${known.join(', ')}.',
      span: id.span,
      hint: didYouMean(id.value, known),
    );
  }

  /// Whether awgen could not reach the project once [id] has [values].
  bool locksOut(String id, Map<String, dynamic> values) => false;

  /// Whether the server does not give back [field] of [was], so that it
  /// cannot be compared.
  bool isHidden(SettingField field, ServerSetting? was) => field.isSecret;

  /// Whether [was], of the server, and [now], of the spec, are the same
  /// value of [field].
  bool isSame(SettingField field, Object? was, Object? now) =>
      isSameValue(field.type, was, now);

  /// Why [item] is not to be, or null when it may.
  String? forbids(DeclaredSetting item) => null;

  /// What goes without saying when [written] are the fields of something,
  /// which the server has when it is not [isNew]. [fromVariables] are the
  /// ones a variable gave.
  Map<String, dynamic> implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => const {};

  /// What the server has of the section.
  Future<List<ServerSetting>> read(SettingsReader reader);

  /// What makes [id] of [kind] with [values], or null when the server
  /// cannot be asked to; [refusal] says why then.
  List<SettingRequest>? create(
    String id,
    String? kind,
    Map<String, dynamic> values,
  );

  /// Why [create] gives nothing.
  String get refusal => '';

  /// What changes [was]. [all] is everything it is to be, with the secrets
  /// that are known, [changed] the names of what differs. Null when it has
  /// to be made anew.
  List<SettingRequest>? update(
    ServerSetting was,
    Map<String, dynamic> all,
    Set<String> changed,
  );

  /// What deletes [was].
  SettingRequest delete(ServerSetting was) =>
      throw StateError('$name is never deleted');

  /// Whether an app in use may not survive that [field] of [id] goes from
  /// [was] to [now].
  bool breaks(String id, String field, Object? was, Object? now) => false;

  /// Whether an app in use may not survive the deletion.
  bool get breaksOnDelete => false;
}

/// Whether [was] and [now] are the same value of [type]: a list of text has
/// no order, and no text is the same as an empty one.
bool isSameValue(SettingType type, Object? was, Object? now) => switch (type) {
  SettingType.texts =>
    _listOf(was).length == _listOf(now).length &&
        _listOf(was).containsAll(_listOf(now)),
  SettingType.text => '${was ?? ''}' == '${now ?? ''}',
  SettingType.json => _isSameJson(was, now),
  _ => was == now,
};

Set<Object?> _listOf(Object? value) => {...?(value as List<dynamic>?)};

bool _isSameJson(Object? a, Object? b) => switch ((a, b)) {
  (final Map<String, dynamic> a, final Map<String, dynamic> b) =>
    a.length == b.length &&
        a.entries.every(
          (entry) =>
              b.containsKey(entry.key) &&
              _isSameJson(entry.value, b[entry.key]),
        ),
  (final List<dynamic> a, final List<dynamic> b) =>
    a.length == b.length &&
        a.indexed.every((item) => _isSameJson(item.$2, b[item.$1])),
  _ => a == b,
};

bool _isOff(Object? was, Object? now) => was == true && now == false;

bool _isOn(Object? was, Object? now) => was != true && now == true;

/// Whether [now] is less than [was], where 0 is no limit at all.
bool _isLess(Object? was, Object? now) =>
    now is int && was is int && now != 0 && (was == 0 || now < was);

/// What can only be switched on and off.
final class _Switches extends SettingsSection {
  const _Switches(super.name, this._key, this._path, this.known, {this.always});

  final String _key;
  final String _path;

  /// The one awgen itself cannot do without.
  final String? always;

  @override
  final List<String> known;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => const {
    'enabled': _enabled,
  };

  @override
  String? shortField(String id) => 'enabled';

  @override
  bool locksOut(String id, _Json values) =>
      id == always && values['enabled'] == false;

  @override
  String? forbids(DeclaredSetting item) {
    bool isOff(SettingValue? value) => switch (value) {
      WrittenValue(:final value) => value == false,
      EnvironmentValue(:final values) => values.values.any(isOff),
      // Looked at again when the value is known.
      VariableValue() || null => false,
    };
    return item.id == always && isOff(item.values['enabled'])
        ? '`${item.place}` cannot be switched off: awgen could not reach the '
              'project any more.'
        : null;
  }

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item
        in ((await reader.project())[_key] as List<dynamic>).cast<_Json>())
      ServerSetting(item[r'$id'] as String, {'enabled': item['enabled']}),
  ];

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  String get refusal => 'this server does not have it';

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '/project/$_path/${was.id}', all),
  ];

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      _isOff(was, now);
}

final class _OAuth2 extends SettingsSection {
  const _OAuth2() : super('auth.oauth2');

  @override
  Iterable<String> get known => oauth2Providers.keys;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      oauth2Providers[id] ?? const {};

  @override
  String? shortField(String id) => 'enabled';

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    // A secret is given to sign in with.
    if (fieldsOf(id, null).values.any(
      (field) => field.isSecret && written.contains(field.name),
    ))
      'enabled': true,
  };

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/oauth2', 'providers'))
      ServerSetting(item[r'$id'] as String, item),
  ];

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  String get refusal => 'this server does not have it';

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '/project/oauth2/${was.id}', {
      for (final MapEntry(key: name, :value) in all.entries)
        if (changed.contains(name) ||
            // Left out, it is switched on when the credentials are right.
            name == 'enabled' ||
            fieldsOf(was.id, null)[name]!.isSecret)
          name: value,
    }),
  ];

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      _isOff(was, now);
}

/// The fields of each OAuth2 provider of Appwrite 2.8.
final Map<String, Map<String, SettingField>> oauth2Providers = () {
  const prompt = SettingField('prompt', SettingType.texts);
  final native = [
    const SettingField('nativeClientIds', SettingType.texts),
    _flag('nativeEnabled'),
  ];
  // The id, the secret and the rest, where they are not `clientId` and
  // `clientSecret` alone.
  final own = <String, (String, String, List<SettingField>)>{
    'apple': (
      'serviceId',
      'p8File',
      [_text('keyId'), _text('teamId'), ...native],
    ),
    'auth0': ('clientId', 'clientSecret', [_text('endpoint'), prompt]),
    'authentik': ('clientId', 'clientSecret', [_text('endpoint')]),
    'bitbucket': ('key', 'secret', []),
    'clerk': ('clientId', 'clientSecret', [_text('endpoint')]),
    'dailymotion': ('apiKey', 'apiSecret', []),
    'discord': ('clientId', 'clientSecret', [prompt]),
    'disqus': ('publicKey', 'secretKey', []),
    'dropbox': ('appKey', 'appSecret', []),
    'etsy': ('keyString', 'sharedSecret', []),
    'facebook': ('appId', 'appSecret', []),
    'fusionauth': ('clientId', 'clientSecret', [_text('endpoint')]),
    'github': ('clientId', 'clientSecret', [prompt]),
    'gitlab': ('applicationId', 'secret', [_text('endpoint')]),
    'google': ('clientId', 'clientSecret', [prompt, ...native]),
    'kakao': ('clientId', 'clientSecret', [prompt]),
    'keycloak': (
      'clientId',
      'clientSecret',
      [_text('endpoint'), _text('realmName')],
    ),
    'linkedin': ('clientId', 'primaryClientSecret', []),
    'microsoft': (
      'applicationId',
      'applicationSecret',
      [_text('tenant'), prompt],
    ),
    'notion': ('oauthClientId', 'oauthClientSecret', []),
    'oidc': (
      'clientId',
      'clientSecret',
      [
        _text('wellKnownURL'),
        _text('authorizationURL'),
        _text('tokenURL'),
        _text('userInfoURL'),
        prompt,
        _integer('maxAge'),
      ],
    ),
    'okta': (
      'clientId',
      'clientSecret',
      [_text('domain'), _text('authorizationServerId'), prompt],
    ),
    'paypal': ('clientId', 'secretKey', []),
    'paypalSandbox': ('clientId', 'secretKey', []),
    'salesforce': ('customerKey', 'customerSecret', [prompt]),
    'stripe': ('clientId', 'apiSecretKey', []),
    'tradeshift': ('oauth2ClientId', 'oauth2ClientSecret', []),
    'tradeshiftBox': ('oauth2ClientId', 'oauth2ClientSecret', []),
    'x': ('customerKey', 'secretKey', []),
    'zoho': ('clientId', 'clientSecret', [prompt]),
  };
  const all = [
    'amazon', 'apple', 'appwrite', 'atlassian', 'auth0', 'authentik', //
    'autodesk', 'bird', 'bitbucket', 'bitly', 'box', 'clerk', 'cloudflare',
    'dailymotion', 'discord', 'disqus', 'dropbox', 'etsy', 'facebook',
    'figma', 'fusionauth', 'github', 'gitlab', 'google', 'huggingface',
    'instagram', 'kakao', 'keycloak', 'kick', 'line', 'linear', 'linkedin',
    'microsoft', 'naver', 'netlify', 'notion', 'oidc', 'okta', 'patreon',
    'paypal', 'paypalSandbox', 'podio', 'railway', 'reddit', 'resend',
    'roblox', 'salesforce', 'slack', 'spotify', 'strava', 'stripe',
    'supabase', 'tiktok', 'tradeshift', 'tradeshiftBox', 'twitch', 'vercel',
    'vipps', 'vippsSandbox', 'vk', 'webflow', 'wordpress', 'workos', 'x',
    'yahoo', 'yandex', 'zoho', 'zoom',
  ];
  return {
    for (final id in all)
      id: switch (own[id]) {
        (final client, final secret, final rest) => _fields([
          _enabled,
          _text(client),
          _secret(secret),
          ...rest,
        ]),
        null => _fields([
          _enabled,
          _text('clientId'),
          _secret('clientSecret'),
        ]),
      },
  };
}();

final class _Policies extends SettingsSection {
  const _Policies() : super('auth.policies');

  static final _all = <String, _Fields>{
    for (final id in const [
      'session-alert', 'session-invalidation', 'deny-aliased-email', //
      'deny-disposable-email', 'deny-free-email', 'deny-corporate-email',
      'deny-realtime-guests', 'account-devices',
    ])
      id: const {'enabled': _enabled},
    for (final id in const ['password-dictionary', 'password-personal-data'])
      id: _fields([
        _enabled,
        const SettingField('denyList', SettingType.texts),
      ]),
    for (final id in const ['password-history', 'session-limit', 'user-limit'])
      id: _fields([_integer('total')]),
    'password-strength': _fields([
      _integer('min'),
      for (final name in const ['uppercase', 'lowercase', 'number', 'symbols'])
        _flag(name),
    ]),
    'password-pwned': _fields([_enabled, _flag('sessions'), _flag('users')]),
    'password-rotation': _fields([_enabled, _integer('maxAge')]),
    'session-duration': _fields([_integer('duration')]),
    'membership-privacy': _fields([
      for (final name in const [
        'userId', 'userEmail', 'userPhone', 'userName', 'userMFA', //
        'userAccessedAt',
      ])
        _flag(name),
    ]),
    'mfa-factors': _fields([
      for (final name in const ['totp', 'email', 'phone', 'custom'])
        _flag(name),
    ]),
    'passkey': _fields([_text('rpId')]),
  };

  @override
  Iterable<String> get known => _all.keys;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _all[id] ?? const {};

  @override
  String? shortField(String id) {
    final fields = fieldsOf(id, null).keys;
    return fields.contains('enabled')
        ? 'enabled'
        : fields.length == 1
        ? fields.single
        : null;
  }

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/policies', 'policies'))
      ServerSetting(item[r'$id'] as String, item),
  ];

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  String get refusal => 'this server does not have it';

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '/project/policies/${was.id}', {
      ...all,
      // It answers 0 for no history and takes null for it.
      if (was.id == 'password-history' && all['total'] == 0) 'total': null,
    }),
  ];

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      switch (id) {
        'session-limit' || 'user-limit' => _isLess(was, now),
        'session-duration' => _isLess(was, now),
        'session-invalidation' || 'password-rotation' =>
          field == 'enabled' ? _isOn(was, now) : _isLess(was, now),
        'password-strength' =>
          _isOn(was, now) || (now is int && was is int && now > was),
        'mfa-factors' => _isOff(was, now),
        'passkey' => was != '' && was != null,
        'membership-privacy' => _isOff(was, now),
        _ => id.startsWith('deny-') && _isOn(was, now),
      };
}

/// The apps that may reach the project: one section for each kind.
final class _Platforms extends SettingsSection {
  const _Platforms(this._kind, this._field) : super('platforms.$_kind');

  final String _kind;
  final String _field;

  @override
  bool get isListed => true;
  @override
  bool get isSplit => true;
  @override
  bool get isComplete => true;
  @override
  bool get breaksOnDelete => true;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    _text('name'),
    if (_kind == 'android')
      const SettingField('fingerprints', SettingType.texts),
  ]);

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    if (isNew) 'name': id,
  };

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/platforms', 'platforms'))
      if (item['type'] == _kind)
        ServerSetting(
          item[_field] as String,
          item,
          serverId: item[r'$id'] as String,
        ),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '/project/platforms/$_kind', {
      'platformId': 'unique()',
      _field: id,
      ...values,
    }),
  ];

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PUT', '/project/platforms/$_kind/${was.serverId}', {
      _field: was.id,
      ...all,
    }),
  ];

  @override
  SettingRequest delete(ServerSetting was) =>
      SettingRequest('DELETE', '/project/platforms/${was.serverId}');
}

final class _MockPhones extends SettingsSection {
  const _MockPhones() : super('auth.mockPhones');

  @override
  bool get isSplit => true;
  @override
  bool get isComplete => true;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _fields([_text('otp', isNeeded: true)]);

  @override
  String? shortField(String id) => 'otp';

  @override
  void checkId(SpecText id) {
    if (RegExp(r'^\+\d{7,15}$').hasMatch(id.value)) return;
    throw GenerationException(
      'Settings, `$name`: `$id` is not a phone number, such as '
      '"+15005550100".',
      span: id.span,
    );
  }

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/mock-phones', 'mockNumbers'))
      ServerSetting(item['number'] as String, item),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '/project/mock-phones', {'number': id, ...values}),
  ];

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PUT', '/project/mock-phones/${was.id}', all),
  ];

  @override
  SettingRequest delete(ServerSetting was) =>
      SettingRequest('DELETE', '/project/mock-phones/${was.id}');
}

final class _Keys extends SettingsSection {
  const _Keys() : super('keys');

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    _text('name'),
    const SettingField('scopes', SettingType.texts),
    _text('expire'),
    _text('description'),
  ]);

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/keys', 'keys'))
      ServerSetting(
        item[r'$id'] as String,
        {
          for (final name in fieldsOf('', null).keys) name: item[name],
        },
        // The key that asks.
        kind: item['secret'] == reader.api.apiKey ? ownKey : null,
      ),
  ];

  /// The kind of the key awgen works with.
  static const ownKey = 'own';

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  bool isSame(SettingField field, Object? was, Object? now) {
    if (field.name != 'expire') return super.isSame(field, was, now);
    final before = _time(was);
    final after = _time(now);
    return before == null || after == null
        ? before == after
        : before.isAtSameMomentAs(after);
  }

  @override
  String? forbids(DeclaredSetting item) => switch (item.values['expire']) {
    WrittenValue(:final String value)
        when value.isNotEmpty && _time(value) == null =>
      '`${item.place}`: `expire` is a time such as "2027-12-31" or '
          '"2027-12-31T12:00:00Z".',
    _ => null,
  };

  /// [value] as a time: one without a zone is in UTC. Null for none.
  static DateTime? _time(Object? value) {
    final time = DateTime.tryParse('${value ?? ''}');
    if (time == null || time.isUtc) return time;
    return DateTime.tryParse(
      '$value${'$value'.contains(RegExp('[T ]')) ? '' : 'T00:00:00'}Z',
    );
  }

  @override
  String get refusal =>
      'the server does not let a key create a key, and shows only the ones '
      'with no more scopes than the key of awgen has: create it in the '
      'console and put its id here';

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PUT', '/project/keys/${was.id}', {
      ...all,
      // Nothing is no limit.
      'expire': _time(all['expire'])?.toIso8601String(),
    }),
  ];

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      switch (field) {
        'scopes' => !(now! as List).toSet().containsAll(
          was as List? ?? const [],
        ),
        'expire' => switch ((_time(was), _time(now))) {
          (_, null) => false,
          (null, _) => true,
          (final was?, final now?) => now.isBefore(was),
        },
        _ => false,
      };
}

final class _Labels extends SettingsSection {
  const _Labels() : super('project.labels');

  @override
  bool get isSingle => true;
  @override
  String get bareField => 'labels';

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _fields([const SettingField('labels', SettingType.texts)]);

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    ServerSetting('', {'labels': (await reader.project())['labels']}),
  ];

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PUT', '/project/labels', all),
  ];
}

final class _Prefs extends SettingsSection {
  const _Prefs() : super('project.prefs');

  @override
  bool get isSingle => true;
  @override
  String get bareField => 'prefs';

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    const SettingField('prefs', SettingType.json, isQuiet: true),
  ]);

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    ServerSetting('', {
      'prefs': switch ((await reader.project())['prefs']) {
        final _Json prefs => prefs,
        // How PHP writes an empty mapping.
        _ => <String, dynamic>{},
      },
    }),
  ];

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PUT', '/project/prefs', all),
  ];
}

final class _Smtp extends SettingsSection {
  const _Smtp() : super('mail.smtp');

  @override
  bool get isSingle => true;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    _enabled,
    _text('host'),
    _integer('port'),
    _text('username'),
    _secret('password'),
    const SettingField('secure', SettingType.text, allowed: ['tls', 'ssl']),
    _text('senderName'),
    _text('senderEmail'),
    _text('replyToName'),
    _text('replyToEmail'),
  ]);

  @override
  String shortField(String id) => 'enabled';

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    if (written.contains('host')) 'enabled': true,
  };

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async {
    final project = await reader.project();
    return [
      ServerSetting('', {
        for (final name in fieldsOf('', null).keys)
          name: project['smtp${name[0].toUpperCase()}${name.substring(1)}'],
      }),
    ];
  }

  @override
  List<SettingRequest>? create(String id, String? kind, _Json values) => null;

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '/project/smtp', {
      for (final MapEntry(key: name, :value) in all.entries)
        if (changed.contains(name) || name == 'enabled' || name == 'password')
          name: value,
    }),
  ];

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      field == 'enabled' ? _isOff(was, now) : was != '' && was != 0;
}

final class _Templates extends SettingsSection {
  const _Templates() : super('mail.templates');

  static const _types = [
    'verification', 'magicSession', 'recovery', 'invitation', //
    'mfaChallenge', 'sessionAlert', 'otpSession', 'otpVerification',
    'otpRecovery',
  ];

  @override
  bool get isNested => true;

  @override
  void checkId(SpecText id) {
    final type = id.value.split('/').first;
    if (_types.contains(type)) return;
    throw GenerationException(
      'Settings, `$name`: there is no letter `$type`. Known: '
      '${_types.join(', ')}.',
      span: id.span,
      hint: didYouMean(type, _types),
    );
  }

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    _text('subject', isNeeded: true),
    const SettingField(
      'message',
      SettingType.text,
      isNeeded: true,
      isQuiet: true,
    ),
    _text('senderName'),
    _text('senderEmail'),
    _text('replyToName'),
    _text('replyToEmail'),
  ]);

  @override
  String placeOf(String id) => '$name.${id.replaceFirst('/', '.')}';

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all(
      '/project/templates/email',
      'templates',
    ))
      ServerSetting('${item['templateId']}/${item['locale']}', item),
  ];

  List<SettingRequest> _write(String id, _Json values) => [
    SettingRequest('PATCH', '/project/templates/email', {
      'templateId': id.split('/').first,
      'locale': id.split('/').last,
      ...values,
    }),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) =>
      _write(id, values);

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => _write(was.id, all);
}

final class _Variables extends SettingsSection {
  const _Variables() : super('variables');

  @override
  bool get isComplete => true;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) => _fields([
    _text('value', isNeeded: true),
    _flag('secret'),
    _text('description'),
  ]);

  @override
  String shortField(String id) => 'value';

  @override
  bool isHidden(SettingField field, ServerSetting? was) =>
      field.name == 'value' && was?.values['secret'] == true;

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {if (isNew) 'secret': fromVariables.contains('value')};

  @override
  void checkId(SpecText id) {
    if (RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(id.value)) return;
    throw GenerationException(
      'Settings, `$name`: `$id` cannot be the name of a variable: letters, '
      'digits and underscores, and no digit first.',
      span: id.span,
    );
  }

  @override
  String? forbids(DeclaredSetting item) {
    bool isWritten(SettingValue? value) => switch (value) {
      WrittenValue() => true,
      EnvironmentValue(:final values) => values.values.any(isWritten),
      VariableValue() || null => false,
    };
    final secret = item.values['secret'];
    return secret is WrittenValue &&
            secret.value == true &&
            isWritten(item.values['value'])
        ? '`${item.place}` is a secret, and the spec is no place for one. '
              'Write `value: {env: NAME}` and set the variable NAME.'
        : null;
  }

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/project/variables', 'variables'))
      ServerSetting(
        item['key'] as String,
        item,
        serverId: item[r'$id'] as String,
      ),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '/project/variables', {
      'variableId': 'unique()',
      'key': id,
      ...values,
    }),
  ];

  @override
  List<SettingRequest>? update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) =>
      // What is hidden stays hidden.
      was.values['secret'] == true && all['secret'] == false
      ? null
      : [
          SettingRequest('PUT', '/project/variables/${was.serverId}', {
            for (final MapEntry(key: name, :value) in all.entries)
              if (changed.contains(name) || name == 'value') name: value,
          }),
        ];

  @override
  SettingRequest delete(ServerSetting was) =>
      SettingRequest('DELETE', '/project/variables/${was.serverId}');

  @override
  bool get breaksOnDelete => true;
}

/// Things with an id the spec gives them, each at a path of its own.
base class _Items extends SettingsSection {
  const _Items(
    super.name, {
    required this.path,
    required this.listKey,
    required this.idKey,
    required this.fields,
    this.method = 'PATCH',
    this.isComplete = true,
    this.short,
  });

  final String path;
  final String listKey;
  final String idKey;
  final List<SettingField> fields;
  final String method;
  final String? short;

  @override
  final bool isComplete;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _fields(fields);

  @override
  String? shortField(String id) => short;

  @override
  void checkId(SpecText id) {
    if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(id.value)) {
      return;
    }
    throw GenerationException(
      'Settings, `$name`: `$id` cannot be an id: up to 36 letters, digits, '
      'periods, hyphens and underscores, and a letter or a digit first.',
      span: id.span,
    );
  }

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    if (isNew) 'name': id,
  };

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all(path, listKey))
      ServerSetting(item[r'$id'] as String, item),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', path, {idKey: id, ...values}),
  ];

  @override
  List<SettingRequest>? update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest(method, '$path/${was.id}', {
      for (final MapEntry(key: name, :value) in all.entries)
        // A `PUT` resets what it is not told.
        if (method == 'PUT' || changed.contains(name)) name: value,
    }),
  ];

  @override
  SettingRequest delete(ServerSetting was) =>
      SettingRequest('DELETE', '$path/${was.id}');
}

final class _Webhooks extends _Items {
  _Webhooks()
    : super(
        'webhooks',
        path: '/webhooks',
        listKey: 'webhooks',
        idKey: 'webhookId',
        method: 'PUT',
        fields: [
          _text('name'),
          _text('url', isNeeded: true),
          const SettingField('events', SettingType.texts, isNeeded: true),
          _enabled,
          _flag('tls'),
          _text('authUsername'),
          _secret('authPassword'),
          _secret('secret'),
          _text('description'),
        ],
      );

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    if (changed.any((name) => name != 'secret'))
      SettingRequest(
        'PUT',
        '$path/${was.id}',
        {
          ...all,
        }..remove('secret'),
      ),
    if (all['secret'] case final secret?)
      SettingRequest('PATCH', '$path/${was.id}/secret', {'secret': secret}),
  ];
}

final class _Profiles extends _Items {
  _Profiles()
    : super(
        'videoProfiles',
        path: '/project/videos/profiles',
        listKey: 'profiles',
        idKey: 'profileId',
        fields: [
          _text('name'),
          for (final name in const [
            'videoBitRate', 'audioBitRate', 'width', 'height', //
          ])
            _integer(name, isNeeded: true),
          _text('codec'),
        ],
      );

  @override
  List<SettingRequest>? update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) =>
      // The one thing the server cannot change.
      changed.contains('codec') ? null : super.update(was, all, changed);
}

final class _Providers extends _Items {
  _Providers()
    : super(
        'messaging.providers',
        path: '/messaging/providers',
        listKey: 'providers',
        idKey: 'providerId',
        fields: const [],
      );

  static final Map<String, _Fields> _kinds = () {
    final from = [
      _text('fromName'),
      _text('fromEmail'),
      _text('replyToName'),
      _text('replyToEmail'),
    ];
    return {
      for (final MapEntry(key: type, value: own) in {
        'apns': [
          _secret('authKey'),
          _text('authKeyId'),
          _text('teamId'),
          _text('bundleId'),
          _flag('sandbox'),
        ],
        'appwrite': [_integer('qos'), _integer('expiry')],
        'bird-email': [_secret('apiKey'), ...from],
        'bird-sms': [_text('from'), _secret('apiKey')],
        'fcm': [
          const SettingField(
            'serviceAccountJSON',
            SettingType.json,
            isSecret: true,
          ),
        ],
        'mailgun': [
          _secret('apiKey'),
          _text('domain'),
          _flag('isEuRegion'),
          ...from,
        ],
        'msg91': [_text('templateId'), _text('senderId'), _secret('authKey')],
        'resend': [_secret('apiKey'), ...from],
        'sendgrid': [_secret('apiKey'), ...from],
        'ses': [
          _text('accessKey'),
          _secret('secretKey'),
          _text('region'),
          ...from,
        ],
        'smtp': [
          _text('host', isNeeded: true),
          _integer('port'),
          _text('username'),
          _secret('password'),
          const SettingField(
            'encryption',
            SettingType.text,
            allowed: ['none', 'ssl', 'tls'],
          ),
          _flag('autoTLS'),
          _text('mailer'),
          ...from,
        ],
        'telesign': [_text('from'), _text('customerId'), _secret('apiKey')],
        'textmagic': [_text('from'), _text('username'), _secret('apiKey')],
        'twilio': [_text('from'), _text('accountSid'), _secret('authToken')],
        // The server gives back neither of the two.
        'vonage': [_text('from'), _secret('apiKey'), _secret('apiSecret')],
      }.entries)
        type: _fields([_text('name'), _enabled, ...own]),
    };
  }();

  @override
  Map<String, Map<String, SettingField>> get kinds => _kinds;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _kinds[kind] ?? const {};

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    if (isNew) ...{'name': id, 'enabled': true},
  };

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all(path, listKey))
      ServerSetting(
        item[r'$id'] as String,
        {
          // An empty mapping comes as a list.
          for (final key in const ['credentials', 'options'])
            if (item[key] case final _Json part) ...part,
          'name': item['name'],
          'enabled': item['enabled'],
        },
        kind: item['provider'] == 'bird'
            ? 'bird-${item['type']}'
            : item['provider'] as String,
      ),
  ];

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '$path/$kind', {idKey: id, ...values}),
  ];

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '$path/${was.kind}/${was.id}', {
      for (final MapEntry(key: name, :value) in all.entries)
        if (changed.contains(name) ||
            name == 'enabled' ||
            _kinds[was.kind]![name]!.isSecret)
          name: value,
    }),
  ];

  @override
  bool get breaksOnDelete => true;

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      field == 'enabled' && _isOff(was, now);
}

/// The monitors of usage. Those that probe a target are of Appwrite Cloud
/// alone, and are left as they are.
final class _Monitors extends _Items {
  _Monitors()
    : super(
        'monitors',
        path: '/monitors',
        listKey: 'monitors',
        idKey: 'monitorId',
        short: 'when',
        fields: [
          _text('name'),
          _text('when', isNeeded: true),
          for (final type in _resources) _text(type),
          _integer('window'),
          _integer('cooldown'),
          _enabled,
          const SettingField(
            'notify',
            SettingType.texts,
            allowed: ['owner', 'developer'],
          ),
          const SettingField(
            'severity',
            SettingType.text,
            allowed: ['info', 'warning', 'error', 'critical'],
          ),
          _text('escalationId'),
        ],
      );

  static const _resources = ['database', 'bucket', 'function', 'site'];

  /// The least seconds the server takes.
  static const _least = {'window': 60, 'cooldown': 300};

  @override
  String? forbids(DeclaredSetting item) {
    final written = {
      for (final MapEntry(:key, :value) in item.values.entries)
        if (value case WrittenValue(:final value)) key: value,
    };
    for (final MapEntry(key: name, value: least) in _least.entries) {
      if (written[name] case final int value
          when value < least || value > 2592000) {
        return '`${item.place}`: `$name` is from $least to 2592000 seconds.';
      }
    }
    final resources = _resources.where(item.values.containsKey);
    if (resources.length > 1) {
      return '`${item.place}`: a monitor watches one thing or the whole '
          'project, and not ${resources.join(' and ')} at once.';
    }
    try {
      for (final value in switch (item.values['when']) {
        final WrittenValue value => [value],
        EnvironmentValue(:final values) => values.values,
        _ => const <SettingValue>[],
      }) {
        if (value case WrittenValue(:final value)) {
          _check(
            MonitorRule.parse('$value', place: item.place),
            resources.firstOrNull,
            item.place,
          );
        }
      }
    } on GenerationException catch (e) {
      return [e.message, ?e.hint].join(' ');
    }
    return null;
  }

  static void _check(MonitorRule rule, String? type, String place) {
    final types = monitorMetrics[rule.metric];
    if (type == null || types == null || types.contains(type)) return;
    throw GenerationException(
      '`$place`: `${rule.metric}` is not counted for one $type, only for '
      '${['the whole project', for (final one in types) 'a $one'].join(', ')}.',
    );
  }

  @override
  _Json implied(
    String id,
    Set<String> written, {
    required bool isNew,
    Set<String> fromVariables = const {},
  }) => {
    ...super.implied(id, written, isNew: isNew),
    // Not told of one thing, it is of the whole project.
    if (!isNew &&
        (written.contains('when') || _resources.any(written.contains)))
      for (final type in _resources) type: '',
  };

  @override
  bool isSame(SettingField field, Object? was, Object? now) =>
      field.name == 'when'
      ? '$was' == '${MonitorRule.parse('$now', place: name)}'
      : super.isSame(field, was, now);

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all(path, listKey))
      if (item['type'] == 'usage')
        ServerSetting(item[r'$id'] as String, {
          ...item,
          'when':
              '${MonitorRule.ofQueries([
                for (final rule in (item['rules'] as List).cast<String>()) //
                jsonDecode(rule) as _Json,
              ])}',
          for (final type in _resources)
            type: item['resourceType'] == type ? item['resourceId'] : '',
        }),
  ];

  _Json _body(String id, _Json values) {
    final place = placeOf(id);
    final type = _resources
        .where((type) => (values[type] ?? '') != '')
        .firstOrNull;
    final rule = MonitorRule.parse('${values['when']}', place: place);
    _check(rule, type, place);
    return {'rules': rule.toQueries(type: type, id: values[type] as String?)};
  }

  _Json _rest(_Json values) => {
    for (final MapEntry(:key, :value) in values.entries)
      if (key != 'when' && !_resources.contains(key)) key: value,
  };

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '$path/usage', {
      idKey: id,
      ..._rest(values),
      // Without it nothing is made.
      if (values.containsKey('when')) ..._body(id, values),
    }),
  ];

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest('PATCH', '$path/usage/${was.id}', {
      for (final MapEntry(:key, :value) in _rest(all).entries)
        if (changed.contains(key)) key: value,
      if (changed.contains('when') || _resources.any(changed.contains))
        ..._body(was.id, all),
    }),
  ];
}

final class _Domains extends SettingsSection {
  const _Domains() : super('domains');

  static final Map<String, _Fields> _kinds = {
    'api': const {},
    'function': _fields([_text('function', isNeeded: true), _text('branch')]),
    'site': _fields([_text('site', isNeeded: true), _text('branch')]),
    'redirect': _fields([
      _text('url', isNeeded: true),
      const SettingField(
        'statusCode',
        SettingType.integer,
        isNeeded: true,
        allowed: ['301', '302', '307', '308'],
      ),
      _text('function'),
      _text('site'),
    ]),
  };

  @override
  bool get isSplit => true;
  @override
  bool get isComplete => true;
  @override
  bool get breaksOnDelete => true;

  @override
  Map<String, Map<String, SettingField>> get kinds => _kinds;

  @override
  Map<String, SettingField> fieldsOf(String id, String? kind) =>
      _kinds[kind] ?? const {};

  @override
  void checkId(SpecText id) {
    if (RegExp(r'^[a-z0-9*-]+(\.[a-z0-9-]+)+$').hasMatch(id.value)) return;
    throw GenerationException(
      'Settings, `$name`: `$id` is not a domain in lower case, such as '
      'api.example.com.',
      span: id.span,
    );
  }

  @override
  String? forbids(DeclaredSetting item) =>
      item.kind == 'redirect' &&
          item.values.containsKey('function') == item.values.containsKey('site')
      ? '`${item.place}`: a redirect belongs to a function or to a site: '
            'write one of `function` and `site`.'
      : null;

  @override
  Future<List<ServerSetting>> read(SettingsReader reader) async => [
    for (final item in await reader.all('/proxy/rules', 'rules'))
      // The others come and go with the deployments.
      if (item['trigger'] == 'manual')
        ServerSetting(
          item['domain'] as String,
          {
            'branch': item['deploymentVcsProviderBranch'],
            'url': item['redirectUrl'],
            'statusCode': item['redirectStatusCode'],
            for (final kind in const ['function', 'site'])
              kind: item['deploymentResourceType'] == kind
                  ? item['deploymentResourceId']
                  : '',
          },
          serverId: item[r'$id'] as String,
          kind: item['type'] == 'deployment'
              ? item['deploymentResourceType'] as String?
              : item['type'] as String,
        ),
  ];

  static _Json _body(String? kind, _Json values) => switch (kind) {
    'function' || 'site' => {
      '${kind}Id': values[kind],
      'branch': values['branch'] ?? '',
    },
    'redirect' => {
      'url': values['url'],
      'statusCode': values['statusCode'],
      for (final owner in const ['function', 'site'])
        if (values[owner] case final String id when id.isNotEmpty) ...{
          'resourceId': id,
          'resourceType': owner,
        },
    },
    _ => const {},
  };

  @override
  List<SettingRequest> create(String id, String? kind, _Json values) => [
    SettingRequest('POST', '/proxy/rules/$kind', {
      'domain': id,
      ..._body(kind, values),
    }),
  ];

  @override
  List<SettingRequest> update(
    ServerSetting was,
    _Json all,
    Set<String> changed,
  ) => [
    SettingRequest(
      'PATCH',
      '/proxy/rules/${was.serverId}/${was.kind}',
      _body(was.kind, {
        ...all,
        // The one it goes to takes the place of the one it went to.
        if (changed.contains('function') && !changed.contains('site'))
          'site': '',
        if (changed.contains('site') && !changed.contains('function'))
          'function': '',
      }),
    ),
  ];

  @override
  SettingRequest delete(ServerSetting was) =>
      SettingRequest('DELETE', '/proxy/rules/${was.serverId}');

  @override
  bool breaks(String id, String field, Object? was, Object? now) =>
      field != 'branch';
}

/// The key awgen itself works with, as [ServerSetting.kind] tells it.
const String ownKeyKind = _Keys.ownKey;

/// Every section awgen sets, in the order it sets them: what others lean on
/// comes first, and what may shut awgen out last.
final List<SettingsSection> settingsSections = [
  const _Labels(),
  const _Prefs(),
  for (final (kind, field) in const [
    ('android', 'applicationId'),
    ('apple', 'bundleIdentifier'),
    ('web', 'hostname'),
    ('linux', 'packageName'),
    ('windows', 'packageIdentifierName'),
  ])
    _Platforms(kind, field),
  const _MockPhones(),
  const _OAuth2(),
  const _Policies(),
  const _Switches('auth.methods', 'authMethods', 'auth-methods', [
    'email-password', 'magic-url', 'email-otp', 'anonymous', 'invites', //
    'jwt', 'phone', 'passkey',
  ]),
  // The letters can be changed only with it.
  const _Smtp(),
  const _Templates(),
  const _Variables(),
  _Webhooks(),
  const _Domains(),
  _Providers(),
  _Items(
    'messaging.topics',
    path: '/messaging/topics',
    listKey: 'topics',
    idKey: 'topicId',
    fields: [
      _text('name'),
      const SettingField('subscribe', SettingType.texts),
      _integer('qos'),
      _integer('expiry'),
      _text('description'),
    ],
  ),
  _Items(
    'teams',
    path: '/teams',
    listKey: 'teams',
    idKey: 'teamId',
    method: 'PUT',
    isComplete: false,
    short: 'name',
    fields: [_text('name')],
  ),
  _Profiles(),
  _Monitors(),
  const _Switches(
    'api.services',
    'services',
    'services',
    [
      'account', 'avatars', 'databases', 'tablesdb', 'locale', 'health', //
      'project', 'storage', 'teams', 'users', 'vcs', 'sites', 'functions',
      'proxy', 'graphql', 'migrations', 'messaging', 'advisor',
    ],
    always: 'project',
  ),
  const _Switches(
    'api.protocols',
    'protocols',
    'protocols',
    ['rest', 'graphql', 'websocket'],
    always: 'rest',
  ),
  const _Keys(),
];

/// The section [name], when awgen sets it.
SettingsSection? sectionNamed(String name) =>
    settingsSections.where((section) => section.name == name).firstOrNull;

/// The sections only Appwrite Cloud has. Their names are taken.
const cloudSections = {
  'auth.ldap', 'auth.oauth2Server', 'waf', 'backups', 'dns', 'analytics', //
};

/// The sections awgen is to set one day, and why it does not yet.
const plannedSections = {
  'escalations':
      'they belong to the organization, and a server of your own has no key '
      'for one. Make them in the console and put the id of one in '
      '`escalationId` of a monitor.',
};
