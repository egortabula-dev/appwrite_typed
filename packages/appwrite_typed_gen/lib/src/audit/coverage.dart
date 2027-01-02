/// How much of a call of the Appwrite SDK the generated clients take over.
enum Cover {
  /// A generated client or the runtime package does the same.
  yes,

  /// They do, but not as the call does it: there is something to decide or
  /// to rewrite.
  partly,

  /// Nothing does: the call stays hand-written.
  no,
}

/// What is known about one method of the SDK.
final class Coverage {
  /// Creates a [Coverage].
  const Coverage(this.cover, {required this.section, this.note});

  /// Whether the call can go.
  final Cover cover;

  /// The heading of the README of `appwrite_typed` that tells about it.
  final String section;

  /// What to know besides, if anything.
  final String? note;
}

const _overview = 'Покрытие API Appwrite';
const _noTransactions = 'Чего нет в транзакциях, сознательно';
const _joins = 'Соединения таблиц: `joins`';

/// What is known about the methods of one service.
final class _Service {
  const _Service(
    this.section, {
    this.covered = '',
    this.partly = const {},
    this.missing = const {},
    this.rest,
    this.restCover = Cover.no,
  });

  /// The heading the covered methods are told under.
  final String section;

  /// The methods that are covered, with spaces between.
  final String covered;

  /// The methods covered with a caveat. The key may name several, with
  /// spaces between.
  final Map<String, String> partly;

  /// The methods not covered, the same way.
  final Map<String, String> missing;

  /// What is said of every other method. Without it the methods above are
  /// all there are.
  final String? rest;

  /// How much of every other method is covered.
  final Cover restCover;

  Coverage? operator [](String method) {
    if (covered.split(' ').contains(method)) {
      return Coverage(Cover.yes, section: section);
    }
    for (final (cover, notes) in [
      (Cover.partly, partly),
      (Cover.no, missing),
    ]) {
      for (final MapEntry(key: methods, value: note) in notes.entries) {
        if (methods.split(' ').contains(method)) {
          return Coverage(
            cover,
            section: cover == Cover.no ? _overview : section,
            note: note,
          );
        }
      }
    }
    return rest == null
        ? null
        : Coverage(restCover, section: _overview, note: rest);
  }

  Set<String> get _named => {
    for (final names in [covered, ...partly.keys, ...missing.keys])
      ...names.split(' ').where((name) => name.isNotEmpty),
  };
}

const _cloudOnly = 'only Appwrite Cloud has it';
const _project =
    'not in code: `awgen apply` does it by the `settings` of the spec';
const _schema =
    'not in code: `awgen apply` does it by the `schema` of the spec';
const _deploy = 'not in code: `awgen deploy` does it for functions in Dart';
const _old =
    'the old documents API: a generated client works with the same rows '
    'through TablesDB';

const _transactions =
    'createTransaction updateTransaction createOperations getTransaction '
    'listTransactions deleteTransaction';

const _rows =
    'getRow listRows createRow updateRow upsertRow deleteRow '
    'incrementRowColumn decrementRowColumn $_transactions';

const _aggregated = <String, String>{
  'createQuery':
      'for aggregates, as `aggregates` of the spec; a list is read with '
      '`list` or a named query',
};

const _documents = _Service(
  'Выбор операций',
  partly: {
    'getDocument listDocuments createDocument updateDocument upsertDocument '
            'deleteDocument incrementDocumentAttribute '
            'decrementDocumentAttribute $_transactions createQuery':
        _old,
    'createDocuments upsertDocuments updateDocuments deleteDocuments':
        '$_old, many rows at once only in a package with `target: server`',
  },
  rest: _schema,
  restCover: Cover.partly,
);

const _documentsDb = _Service(
  _overview,
  rest: 'DocumentsDB is not covered yet',
);

const _graphql = _Service(
  _overview,
  rest: 'not covered on purpose: GraphQL repeats the REST API',
);

const _cloud = _Service(_overview, rest: _cloudOnly);

const _client = _Service(
  _overview,
  missing: {
    'ping':
        'not covered on purpose: the failures of the clients tell when the '
        'server is away',
    'call': 'a request made by hand',
  },
);

const _videos =
    'list create listCodecs get update delete listCaptions createCaption '
    'updateCaption deleteCaption getCmafHlsManifest getCmafDashManifest '
    'getDashManifest getHlsManifest getCaptionManifest listRenditions '
    'getRendition deleteRendition getThumbnail getTimeline';

const _locale =
    'get listCodes listContinents listCountries listCountriesEU '
    'listCountriesPhones listCurrencies listLanguages';

const _images =
    'getBrowser getCreditCard getFavicon getFlag getImage getInitials '
    'getPhoto getQR getScreenshot';

const _files =
    'listFiles createFile getFile updateFile deleteFile getFileDownload '
    'getFilePreview getFileView';

const _vectors =
    'getDocument listDocuments createDocument updateDocument upsertDocument '
    'deleteDocument createQuery $_transactions';

const _teams =
    'list create get updateName delete listMemberships createMembership '
    'getMembership updateMembership deleteMembership updateMembershipStatus '
    'getPrefs updatePrefs';

const _installations = <String, String>{
  'listInstallations createInstallation getInstallation updateInstallation '
          'deleteInstallation':
      _cloudOnly,
};

const _cloudAccount = <String, String>{
  'listConsents getConsent deleteConsent listConsentTokens getConsentToken '
          'deleteConsentToken createLDAPSession':
      _cloudOnly,
};

/// The services of `appwrite`, the SDK of applications.
const _flutter = <String, _Service>{
  'Client': _client,
  'TablesDB': _Service('Выбор операций', covered: _rows, partly: _aggregated),
  'Databases': _documents,
  'DocumentsDB': _documentsDb,
  'VectorsDB': _Service(
    'VectorsDB: векторы и поиск ближайших',
    covered: _vectors,
  ),
  'Realtime': _Service(
    'Realtime: события строк',
    covered: 'subscribe disconnect upsertPresence',
  ),
  'Push': _Service(
    'Пуши по MQTT: `PushClient`',
    covered: 'subscribe onOpen onClose onError close',
    partly: {
      'setForeground backgroundStatus requestExactAlarms '
              'requestIgnoreBatteryOptimizations getInitialNotification '
              'onNotificationOpened setTracking':
          'the set-up of the application stays with `Push` of the SDK',
    },
  ),
  'Account': _Service(
    'Авторизация',
    covered:
        'get create createDevice getDevice deleteDevice updateDeviceSession '
        'updateEmail listIdentities deleteIdentity createJWT listMemberships '
        'updateMFA createMfaAuthenticator createMFAAuthenticator '
        'updateMfaAuthenticator updateMFAAuthenticator '
        'deleteMfaAuthenticator deleteMFAAuthenticator createMfaChallenge '
        'createMFAChallenge updateMfaChallenge updateMFAChallenge '
        'listMfaFactors listMFAFactors getMfaRecoveryCodes '
        'getMFARecoveryCodes createMfaRecoveryCodes createMFARecoveryCodes '
        'updateMfaRecoveryCodes updateMFARecoveryCodes updateName '
        'listPasskeys createPasskey updatePasskey deletePasskey '
        'updatePasskeyVerification updatePassword updatePhone updatePrefs '
        'createRecovery updateRecovery createRecoveryOTP updateRecoveryOTP '
        'listSessions deleteSessions createAnonymousSession '
        'createEmailPasswordSession createIdTokenSession '
        'updateMagicURLSession createOAuth2Session updatePhoneSession '
        'createSession getSession updateSession deleteSession updateStatus '
        'createPushTarget updatePushTarget deletePushTarget '
        'createEmailToken createMagicURLToken createPasskeyToken '
        'updatePasskeyToken createPhoneToken createEmailVerification '
        'createVerification updateEmailVerification updateVerification '
        'createEmailVerificationOTP updateEmailVerificationOTP '
        'createPhoneVerification updatePhoneVerification',
    partly: {
      'createOAuth2Token': '`createOAuthToken` returns the token itself',
      'getPrefs': 'the preferences come with the account',
      'getPasskey': 'a passkey is found in the list',
    },
    missing: _cloudAccount,
  ),
  'Storage': _Service('Storage: бакеты и файлы', covered: _files),
  'Videos': _Service('Videos: видео из файлов бакета', covered: _videos),
  'Functions': _Service(
    'Функции: вызов с клиента',
    covered: 'createExecution getExecution listExecutions',
  ),
  'Messaging': _Service(
    'Messaging: подписка на темы',
    covered: 'createSubscriber deleteSubscriber',
  ),
  'Teams': _Service('Команды', covered: _teams, missing: _installations),
  'Avatars': _Service(
    'Avatars: флаги, иконки, инициалы, QR',
    covered: '$_images updatePhoto deletePhoto',
  ),
  'Locale': _Service(
    'Locale: страны, телефонные коды, языки',
    covered: _locale,
  ),
  'Presences': _Service(
    'Presence: кто онлайн',
    covered: 'list upsert update delete',
    partly: {'get': 'a user has one presence: `getOf(userId:)` reads it'},
  ),
  'Graphql': _graphql,
  'Analytics': _cloud,
  'Apps': _cloud,
  'Oauth2': _cloud,
  'Organization': _cloud,
};

/// The services of `dart_appwrite`, the SDK of servers.
const _server = <String, _Service>{
  'Client': _client,
  'TablesDB': _Service(
    'Клиенты таблиц на сервере: `target: server`',
    covered: '$_rows createRows upsertRows updateRows deleteRows listTables',
    partly: _aggregated,
    missing: {
      'listSpecifications createFailover listMigrations createMigration '
              'getMigration deleteMigration createCutover listOperations '
              'getReplicas getStatus':
          _cloudOnly,
    },
    rest: _schema,
    restCover: Cover.partly,
  ),
  'Databases': _documents,
  'DocumentsDB': _documentsDb,
  'VectorsDB': _Service(
    'VectorsDB и Embeddings на сервере',
    covered:
        '$_vectors createDocuments upsertDocuments updateDocuments '
        'deleteDocuments',
    missing: {
      'listSpecifications createFailover listOperations getReplicas '
              'getStatus':
          _cloudOnly,
    },
    rest: _schema,
    restCover: Cover.partly,
  ),
  'Embeddings': _Service(
    'VectorsDB и Embeddings на сервере',
    covered: 'createTextEmbeddings',
  ),
  'Users': _Service(
    'Пользователи проекта на сервере: `users`',
    covered:
        'list create createArgon2User createBcryptUser listIdentities '
        'deleteIdentity createMD5User createPHPassUser createScryptUser '
        'createScryptModifiedUser createSHAUser get delete updateEmail '
        'updateImpersonator createJWT updateLabels listMemberships updateMfa '
        'updateMFA deleteMfaAuthenticator deleteMFAAuthenticator '
        'getMFAChallenge listMfaFactors listMFAFactors getMfaRecoveryCodes '
        'getMFARecoveryCodes updateMfaRecoveryCodes updateMFARecoveryCodes '
        'createMfaRecoveryCodes createMFARecoveryCodes updateName '
        'listPasskeys getPasskey updatePasskey deletePasskey updatePassword '
        'updatePhone getPrefs updatePrefs listSessions createSession '
        'deleteSessions deleteSession updateStatus listTargets createTarget '
        'getTarget updateTarget deleteTarget createToken '
        'updateEmailVerification updatePhoneVerification',
  ),
  'Account': _Service(
    'Аккаунт того, кто вызвал функцию: `CallerAccountClient`',
    covered:
        'get listSessions getSession listIdentities deleteIdentity '
        'listMfaFactors listMFAFactors updateName updateEmail updatePhone '
        'updatePassword updatePrefs updateMFA updateStatus deleteSession '
        'deleteSessions',
    partly: {'getPrefs': 'the preferences come with the account'},
    missing: _cloudAccount,
    rest: 'only on the device of the user, not in a function',
  ),
  'Storage': _Service(
    'Файлы и бакеты на сервере: `buckets` и `ProjectBuckets`',
    covered:
        '$_files listBuckets createBucket getBucket updateBucket '
        'deleteBucket',
  ),
  'Tokens': _Service(
    'Файлы и бакеты на сервере: `buckets` и `ProjectBuckets`',
    covered: 'list createFileToken get update delete',
  ),
  'Messaging': _Service(
    'Messaging на сервере: `ProjectMessagingClient`',
    covered:
        'listMessages createEmail updateEmail createPush updatePush '
        'createSms createSMS updateSms updateSMS getMessage delete '
        'listTargets listTopics createTopic getTopic updateTopic deleteTopic '
        'listSubscribers createSubscriber getSubscriber deleteSubscriber',
    rest: _project,
    restCover: Cover.partly,
  ),
  'Teams': _Service(
    'Команды на сервере: `ProjectTeamsClient`',
    covered: _teams,
    missing: _installations,
  ),
  'Functions': _Service(
    'Функции на сервере: клиент функции с ключом',
    covered: 'createExecution getExecution listExecutions deleteExecution',
    rest: _deploy,
    restCover: Cover.partly,
  ),
  'Locale': _Service(
    'Locale, Avatars и Presences на сервере',
    covered: _locale,
  ),
  'Avatars': _Service(
    'Locale, Avatars и Presences на сервере',
    covered: '$_images deletePhoto',
    missing: {'updatePhoto': 'an API key is no user with a photo'},
  ),
  'Presences': _Service(
    'Locale, Avatars и Presences на сервере',
    covered: 'list get upsert update delete',
  ),
  'Videos': _Service(
    'Видео на сервере: `VideosClient` с ключом',
    covered: '$_videos createRendition',
  ),
  'Project': _Service(_overview, rest: _project, restCover: Cover.partly),
  'Webhooks': _Service(_overview, rest: _project, restCover: Cover.partly),
  'Proxy': _Service(_overview, rest: _project, restCover: Cover.partly),
  'Monitors': _Service(
    _overview,
    missing: {
      'createDnsMonitor updateDnsMonitor createHttpMonitor '
              'updateHttpMonitor createSmtpMonitor updateSmtpMonitor '
              'createTcpMonitor updateTcpMonitor':
          _cloudOnly,
    },
    rest: _project,
    restCover: Cover.partly,
  ),
  'Alerts': _Service(_overview, rest: 'not covered'),
  'Migrations': _Service(_overview, rest: 'not covered'),
  'Sites': _Service(_overview, rest: 'not covered'),
  'Organization': _Service(_overview, rest: 'not covered'),
  'Advisor': _Service(
    _overview,
    rest: 'not covered on purpose: hints for the console',
  ),
  'Graphql': _graphql,
  'Activities': _cloud,
  'Analytics': _cloud,
  'Apps': _cloud,
  'Backups': _cloud,
  'Domains': _cloud,
  'Mongo': _cloud,
  'Mysql': _cloud,
  'Oauth2': _cloud,
  'Postgresql': _cloud,
  'Waf': _cloud,
};

/// What is known about [method] of [service]. [isServer] is for the services
/// of `dart_appwrite`.
Coverage coverageOf(
  String service,
  String method, {
  required bool isServer,
}) {
  if (service == 'TablesDB' && _transactions.split(' ').contains(method)) {
    return const Coverage(Cover.yes, section: 'Транзакции');
  }
  return (isServer ? _server : _flutter)[service]?[method] ??
      const Coverage(
        Cover.partly,
        section: _overview,
        note:
            'not a method of the SDK the clients are generated for: look up '
            'what replaced it',
      );
}

/// The methods this knows by name, by service, for the test that compares
/// them with the SDK. A service maps to null when all its methods are told
/// about together.
Map<String, Set<String>> namedMethods({required bool isServer}) => {
  for (final MapEntry(key: name, value: service)
      in (isServer ? _server : _flutter).entries)
    name: service._named,
};

/// Whether [service] says something of a method it does not name.
bool coversRest(String service, {required bool isServer}) =>
    (isServer ? _server : _flutter)[service]?.rest != null;

/// The arguments of a call that the generated clients do not take, by the
/// name of the argument, or null for a call without such.
Map<String, Coverage> argumentsOf(String service, String method) =>
    switch ((service, method)) {
      (
        'TablesDB' || 'Databases' || 'VectorsDB',
        'getRow' ||
            'listRows' ||
            'getDocument' ||
            'listDocuments' ||
            'createRows' ||
            'upsertRows' ||
            'updateRows' ||
            'deleteRows' ||
            'createDocuments' ||
            'upsertDocuments' ||
            'updateDocuments' ||
            'deleteDocuments',
      ) =>
        const {
          'transactionId': Coverage(
            Cover.no,
            section: _noTransactions,
            note: 'in a transaction only single writes are covered',
          ),
        },
      ('Avatars', 'getScreenshot') => const {
        'timezone': Coverage(
          Cover.no,
          section: 'Avatars: флаги, иконки, инициалы, QR',
          note: 'the time zone is not covered',
        ),
        'headers': Coverage(
          Cover.no,
          section: 'Avatars: флаги, иконки, инициалы, QR',
          note: 'the headers are not covered',
        ),
      },
      ('Presences', 'list') => const {
        'ttl': Coverage(
          Cover.partly,
          section: 'Presence: кто онлайн',
          note: 'without `ttl`',
        ),
      },
      _ => const {},
    };

/// The methods of `Query` a generated client has no counterpart of.
const queryCoverage = <String, Coverage>{
  'select': Coverage(
    Cover.partly,
    section: 'Выбор колонок',
    note: 'the columns are chosen in the spec, not in the call',
  ),
  'distinct': Coverage(Cover.no, section: 'Не поддержано'),
  'exists': Coverage(Cover.no, section: 'Не поддержано'),
  'notExists': Coverage(Cover.no, section: 'Не поддержано'),
  'elemMatch': Coverage(Cover.no, section: 'Не поддержано'),
  'rightJoin': Coverage(Cover.no, section: 'Не поддержано'),
  'fullOuterJoin': Coverage(Cover.no, section: 'Не поддержано'),
  'crossJoin': Coverage(Cover.no, section: 'Не поддержано'),
  'join': Coverage(
    Cover.partly,
    section: _joins,
    note: 'as `joins` of a named query',
  ),
  'leftJoin': Coverage(
    Cover.partly,
    section: _joins,
    note: 'as `joins` of a named query',
  ),
  'relationship': Coverage(
    Cover.partly,
    section: 'Что читать у связанной строки',
    note: 'as `relations` of a named query',
  ),
};

/// The operation of the spec that gives what [method] of the SDK does, for a
/// row of a table or a file of a bucket.
String? operationOf(String method) => _operations[method];

const _operations = <String, String>{
  'getRow': 'get',
  'listRows': 'list',
  'createRow': 'create',
  'updateRow': 'update',
  'upsertRow': 'upsert',
  'deleteRow': 'delete',
  'incrementRowColumn': 'increment',
  'decrementRowColumn': 'decrement',
  'createRows': 'createRows',
  'upsertRows': 'upsertRows',
  'updateRows': 'updateRows',
  'deleteRows': 'deleteRows',
  'getDocument': 'get',
  'listDocuments': 'list',
  'createDocument': 'create',
  'updateDocument': 'update',
  'upsertDocument': 'upsert',
  'deleteDocument': 'delete',
  'incrementDocumentAttribute': 'increment',
  'decrementDocumentAttribute': 'decrement',
  'createDocuments': 'createRows',
  'upsertDocuments': 'upsertRows',
  'updateDocuments': 'updateRows',
  'deleteDocuments': 'deleteRows',
  'createFile': 'upload',
  'getFile': 'get',
  'listFiles': 'list',
  'updateFile': 'update',
  'deleteFile': 'delete',
  'getFileDownload': 'download',
  'getFileView': 'view',
  'getFilePreview': 'preview',
  'createFileToken': 'tokens',
};

/// The way to sign in, as `auth.methods` of the spec names it, that [method]
/// of `Account` belongs to alone.
String? signInOf(String method) => const {
  'createEmailPasswordSession': 'emailPassword',
  'createEmailToken': 'emailOtp',
  'createPhoneToken': 'phoneOtp',
  'createMagicURLToken': 'magicUrl',
  'createAnonymousSession': 'anonymous',
  'createPasskeyToken': 'passkey',
}[method];
