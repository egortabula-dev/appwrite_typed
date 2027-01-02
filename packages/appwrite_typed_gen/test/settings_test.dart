// The messages are long sentences split over lines.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'settings_json_schema.dart';

typedef _Json = Map<String, dynamic>;

/// A project that keeps its settings the way Appwrite does.
final class _Server {
  _Server._(this._http);

  static Future<_Server> start() async {
    final server = _Server._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    server._http.listen(server._answer);
    return server;
  }

  final HttpServer _http;

  String get endpoint => 'http://127.0.0.1:${_http.port}/v1';

  Future<void> close() => _http.close(force: true);

  final project = <String, dynamic>{
    'authMethods': [
      {r'$id': 'email-password', 'enabled': true},
      {r'$id': 'phone', 'enabled': true},
    ],
    'services': [
      {r'$id': 'project', 'enabled': true},
      {r'$id': 'graphql', 'enabled': true},
    ],
    'protocols': [
      {r'$id': 'rest', 'enabled': true},
      {r'$id': 'graphql', 'enabled': true},
    ],
    'labels': <String>[],
    'prefs': <String>[],
    'smtpEnabled': false,
    'smtpHost': '',
    'smtpPort': 0,
    'smtpPassword': '',
    'smtpSecure': '',
  };

  /// What a list at a path holds, and under which key.
  final lists = <String, (String, List<_Json>)>{
    '/project/oauth2': (
      'providers',
      [
        {
          r'$id': 'google',
          'enabled': false,
          'clientId': '',
          'clientSecret': '',
          'prompt': ['consent'],
          'nativeEnabled': false,
          'nativeClientIds': <String>[],
        },
        {
          r'$id': 'github',
          'enabled': true,
          'clientId': 'gh',
          'clientSecret': '',
          'prompt': <String>[],
        },
      ],
    ),
    '/project/policies': (
      'policies',
      [
        {r'$id': 'session-limit', 'total': 10},
        {r'$id': 'password-history', 'total': 5},
        {
          r'$id': 'password-strength',
          'min': 8,
          'uppercase': false,
          'lowercase': false,
          'number': false,
          'symbols': false,
        },
        {r'$id': 'deny-free-email', 'enabled': false},
      ],
    ),
    '/project/platforms': ('platforms', []),
    '/project/mock-phones': ('mockNumbers', []),
    '/project/keys': ('keys', []),
    '/project/variables': ('variables', []),
    '/project/templates/email': ('templates', []),
    '/project/videos/profiles': ('profiles', []),
    '/webhooks': ('webhooks', []),
    '/proxy/rules': ('rules', []),
    '/messaging/providers': ('providers', []),
    '/messaging/topics': ('topics', []),
    '/teams': ('teams', []),
    '/monitors': ('monitors', []),
  };

  List<_Json> at(String path) => lists[path]!.$2;

  /// What was asked to be written.
  final writes = <String>[];

  /// The paths that are refused, with why.
  final refused = <String, String>{};

  Future<void> _answer(HttpRequest request) async {
    final text = await utf8.decodeStream(request);
    final path = request.uri.path.replaceFirst('/v1', '');
    final (status, body) = _reply(request.method, path, text);
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json;
    if (status != 204) request.response.write(jsonEncode(body));
    await request.response.close();
  }

  (int, Object?) _reply(String method, String path, String text) {
    if (path == '/health/version') return (200, {'version': '2.8.2'});
    if (method == 'GET') {
      if (path == '/project') return (200, project);
      final (key, items) = lists[path]!;
      return (200, {'total': items.length, key: items});
    }
    writes.add('$method $path${text.isEmpty ? '' : ' $text'}');
    if (refused[path] case final why?) {
      return (400, {'message': why, 'type': 'general_argument_invalid'});
    }
    return method == 'DELETE' ? (204, null) : (200, <String, Object>{});
  }
}

void main() {
  late _Server server;
  late Directory root;
  late StringBuffer out;
  late StringBuffer err;

  File file(String name) => File(p.join(root.path, name));

  setUp(() async {
    server = await _Server.start();
    root = Directory.systemTemp.createTempSync('awgen_settings');
  });

  tearDown(() async {
    await server.close();
    root.deleteSync(recursive: true);
  });

  void write(String settings, {bool hasEnvironments = false}) {
    final at = 'endpoint: ${server.endpoint}, project: demo, database: main';
    file('appwrite_typed.yaml').writeAsStringSync('''
appwrite: "2.8"
${hasEnvironments ? '''
environments:
  dev: {$at}
  prod: {$at}
pullFrom: dev''' : '''
endpoint: ${server.endpoint}
project: demo'''}
package: {name: app}
auth: {methods: [anonymous]}
$settings''');
  }

  Future<int> awgen(
    List<String> arguments, {
    Map<String, String> environment = const {},
    List<String>? answers,
    String spec = 'appwrite_typed.yaml',
  }) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      [...arguments, '--spec', file(spec).path],
      out: out,
      err: err,
      environment: {'APPWRITE_API_KEY': 'the-key', ...environment},
      ask: answers == null
          ? null
          : (question, {isSecret = false}) async => answers.removeAt(0),
    );
  }

  Future<String> problem(
    String settings, {
    bool hasEnvironments = false,
  }) async {
    write(settings, hasEnvironments: hasEnvironments);
    expect(
      await awgen(
        [
          'apply',
          '--dry-run',
          if (hasEnvironments) ...['--env', 'dev'],
        ],
        environment: {'APPWRITE_API_KEY_DEV': 'the-key'},
      ),
      2,
      reason: '$out',
    );
    return '$err';
  }

  group('The spec', () {
    test('a secret is not written in it', () async {
      expect(
        await problem('''
settings:
  auth: {oauth2: {google: {clientId: a, clientSecret: hush}}}
'''),
        contains('`clientSecret` is a secret, and the spec is no place'),
      );
      expect(
        await problem('''
settings:
  variables: {TOKEN: {value: hush, secret: true}}
'''),
        contains('`variables.TOKEN` is a secret'),
      );
    });

    test('a name the server does not know is told', () async {
      final told = await problem('''
settings:
  platform: {}
  auth:
    methods: {email: true}
    oauth2: {gogle: true}
    policies: {session-limits: 3}
  webhooks: {a: {url: "https://a.b", event: [x]}}
  messaging: {providers: {a: {type: twillio}}}
  mail: {templates: {verify: {en: {subject: a, message: b}}}}
''');
      for (final one in [
        'unknown key `platform`',
        'there is no `email`',
        'there is no `gogle`',
        'there is no `session-limits`',
        'unknown key `event`',
        'there is no type `twillio`',
        'there is no letter `verify`',
      ]) {
        expect(told, contains(one));
      }
    });

    test('awgen does not shut itself out', () async {
      expect(
        await problem('settings: {api: {services: {project: false}}}\n'),
        contains('awgen could not reach the project any more'),
      );
      write('settings: {api: {protocols: {rest: {env: REST}}}}\n');
      expect(
        await awgen(['apply', '--dry-run'], environment: {'REST': 'false'}),
        2,
      );
      expect('$err', contains('`api.protocols.rest` cannot be switched off'));
    });

    test('a section of Appwrite Cloud, or one to come, is told', () async {
      expect(
        await problem('settings: {waf: {}}\n'),
        contains('`waf` is there only on Appwrite Cloud'),
      );
      expect(
        await problem('settings: {auth: {ldap: {}}}\n'),
        contains('`auth.ldap` is there only on Appwrite Cloud'),
      );
      expect(
        await problem('settings: {escalations: {a: {}}}\n'),
        contains('awgen does not set `escalations` yet'),
      );
    });

    test('`spec.schema.json` has every section and every field', () {
      final json =
          jsonDecode(File('spec.schema.json').readAsStringSync()) as _Json;
      final defs = json[r'$defs'] as _Json;
      expect(defs['settings'], jsonDecode(jsonEncode(settingsJsonSchema())));
      for (final MapEntry(:key, :value) in settingsJsonValues().entries) {
        expect(defs[key], jsonDecode(jsonEncode(value)), reason: key);
      }
    });
  });

  group('apply', () {
    test('changes what differs and leaves the rest alone', () async {
      write('''
settings:
  auth:
    methods: {email-password: true, phone: false}
    policies:
      session-limit: 5
      password-history: 0
      password-strength: {min: 10}
      deny-free-email: false
  project: {labels: [a], prefs: {env: x, list: [1, {b: null}]}}
  api: {protocols: {graphql: false}}
''');
      expect(await awgen(['apply', '--dry-run']), 0);
      expect('$out', '''
To change:
    ~ project.labels: labels [] → [a]
    ~ project.prefs: prefs
  ! ~ auth.policies.session-limit: total 10 → 5
    ~ auth.policies.password-history: total 5 → 0
  ! ~ auth.policies.password-strength: min 8 → 10
  ! ~ auth.methods.phone: enabled true → false
  ! ~ api.protocols.graphql: enabled true → false
`!` marks what a client in use may not survive.
''');
      expect(server.writes, isEmpty);

      expect(await awgen(['apply', '--yes']), 2);
      expect('$err', contains('Pass `--allow-breaking`'));
      expect(server.writes, isEmpty);

      expect(await awgen(['apply'], answers: ['y', 'y']), 0);
      expect(server.writes, [
        'PUT /project/labels {"labels":["a"]}',
        'PUT /project/prefs {"prefs":{"env":"x","list":[1,{"b":null}]}}',
        'PATCH /project/policies/session-limit {"total":5}',
        // The server takes no 0 there.
        'PATCH /project/policies/password-history {"total":null}',
        'PATCH /project/policies/password-strength {"min":10,'
            '"uppercase":false,"lowercase":false,"number":false,'
            '"symbols":false}',
        'PATCH /project/auth-methods/phone {"enabled":false}',
        'PATCH /project/protocols/graphql {"enabled":false}',
      ]);
    });

    test('a list is complete, and deletes only when told to', () async {
      server.at('/project/platforms').addAll([
        {r'$id': 'p1', 'type': 'web', 'name': 'old', 'hostname': 'old.com'},
        {r'$id': 'p2', 'type': 'web', 'name': 'app', 'hostname': 'app.com'},
        {r'$id': 'p3', 'type': 'linux', 'name': 'l', 'packageName': 'l'},
      ]);
      write('''
settings:
  platforms:
    web: [app.com, new.com]
    android: {id: com.a, name: App, fingerprints: ["AA:BB"]}
    linux:
''');
      expect(await awgen(['apply', '--yes']), 0);
      expect(
        '$out',
        contains('''
Only with `--allow-delete`, because something is lost:
  ! - platforms.web.old.com: delete
'''),
      );
      expect(server.writes, [
        'POST /project/platforms/android {"platformId":"unique()",'
            '"applicationId":"com.a","name":"App","fingerprints":["AA:BB"]}',
        'POST /project/platforms/web {"platformId":"unique()",'
            '"hostname":"new.com","name":"new.com"}',
      ]);
      server.writes.clear();
      expect(
        await awgen(['apply', '--yes', '--allow-delete', '--allow-breaking']),
        0,
      );
      // A section with nothing under its name is not an empty one.
      expect(server.writes.last, 'DELETE /project/platforms/p1');
      expect(server.writes, hasLength(3));
    });

    test('a secret is read from a variable and never shown', () async {
      write('''
settings:
  auth:
    oauth2:
      google:
        clientId: {env: GOOGLE_ID}
        clientSecret: {env: GOOGLE_SECRET}
        nativeClientIds: [a, b]
''');
      const id = {'GOOGLE_ID': 'my-id'};
      expect(await awgen(['apply', '--dry-run'], environment: id), 0);
      expect(
        '$out',
        contains(
          '~ auth.oauth2.google: enabled false → true, clientId nothing → '
          'from `GOOGLE_ID`, nativeClientIds [] → [a, b]',
        ),
      );
      expect(await awgen(['apply', '--yes'], environment: id), 2);
      expect('$err', contains('variables that are not set: GOOGLE_SECRET'));
      expect(server.writes, isEmpty);

      const all = {...id, 'GOOGLE_SECRET': 'hush'};
      server.refused['/project/oauth2/google'] = 'Wrong credentials';
      expect(await awgen(['apply', '--yes'], environment: all), 2);
      expect('$err', contains('Failed: auth.oauth2.google'));
      expect('$err$out', isNot(contains('hush')));
      expect('$err$out', isNot(contains('my-id')));
      expect(server.writes.single, contains('"clientSecret":"hush"'));
      expect(server.writes.single, contains('"enabled":true'));
      // Not what nobody changes.
      expect(server.writes.single, isNot(contains('prompt')));
    });

    test('a secret that is there is sent when asked to', () async {
      write('''
settings:
  auth: {oauth2: {github: {clientId: gh, clientSecret: {env: GH}}}}
''');
      const environment = {'GH': 'hush'};
      expect(await awgen(['apply', '--yes'], environment: environment), 0);
      expect('$out', contains('Nothing to change'));
      expect(
        await awgen([
          'apply',
          '--yes',
          '--send-secrets',
        ], environment: environment),
        0,
      );
      expect('$out', contains('auth.oauth2.github: clientSecret from `GH`'));
      expect(
        server.writes.single,
        'PATCH /project/oauth2/github {"enabled":true,"clientSecret":"hush"}',
      );
    });

    test(
      'an API key is changed, never made, and awgen keeps its own',
      () async {
        server.at('/project/keys').addAll([
          {
            r'$id': 'own',
            'name': 'awgen',
            'scopes': ['users.read'],
            'expire': '',
            'secret': 'the-key',
          },
          {
            r'$id': 'backend',
            'name': 'Backend',
            'scopes': ['users.read', 'rows.read'],
            'expire': '2027-12-31T00:00:00.000+00:00',
            'description': '',
            'secret': 'another-secret',
          },
          {
            r'$id': 'spare',
            'name': 'Spare',
            'scopes': <String>[],
            'secret': 'a-third',
          },
        ]);
        write('''
settings:
  keys:
    own: {name: other}
    backend: {scopes: [users.read], expire: 2027-12-31}
    new: {name: New, scopes: [users.read]}
''');
        expect(await awgen(['apply', '--yes', '--allow-breaking']), 2);
        expect(
          '$out',
          allOf(
            contains('not in the spec: spare (Spare)'),
            contains('! ~ keys.backend: scopes [users.read, rows.read] → '),
            contains('~ keys.own: name awgen → other (awgen works with'),
            contains('+ keys.new: name New, scopes [users.read] (the server '),
          ),
        );
        expect('$out', isNot(contains('secret')));
        expect(
          server.writes.single,
          'PUT /project/keys/backend {"name":"Backend","scopes":["users.read"],'
          '"expire":"2027-12-31T00:00:00.000Z","description":""}',
        );
      },
    );

    test('a webhook is told everything, or the server resets it', () async {
      server.at('/webhooks').add({
        r'$id': 'orders',
        'name': 'Orders',
        'url': 'https://a.com/h',
        'events': ['a', 'b'],
        'enabled': false,
        'tls': true,
        'authUsername': 'u',
        'authPassword': '',
        'secret': '',
        'description': '',
      });
      write('''
settings:
  webhooks:
    orders: {url: "https://b.com/h", events: [b, a], secret: {env: S}, authPassword: {env: P}}
''');
      expect(
        await awgen(
          [
            'apply',
            '--yes',
          ],
          environment: {'S': 'one-secret', 'P': 'hush'},
        ),
        0,
      );
      expect(server.writes, [
        'PUT /webhooks/orders {"name":"Orders","url":"https://b.com/h",'
            '"events":["b","a"],"enabled":false,"tls":true,'
            '"authUsername":"u","description":"","authPassword":"hush"}',
        'PATCH /webhooks/orders/secret {"secret":"one-secret"}',
      ]);
    });

    test('what the server cannot change is made anew', () async {
      server.at('/messaging/providers').add({
        r'$id': 'mail',
        'name': 'Mail',
        'provider': 'bird',
        'type': 'email',
        'enabled': true,
        'credentials': <String>[],
        'options': {'fromEmail': 'a@b.c'},
      });
      server.at('/project/variables').add({
        r'$id': 'v1',
        'key': 'A',
        'value': '',
        'secret': true,
        'description': '',
      });
      write('''
settings:
  messaging: {providers: {mail: {type: resend, apiKey: {env: K}}}}
  variables: {A: {value: open, secret: false}}
''');
      const environment = {'K': 'hush'};
      expect(await awgen(['apply', '--yes'], environment: environment), 0);
      expect(server.writes, isEmpty);
      expect(
        await awgen([
          'apply',
          '--yes',
          '--allow-delete',
          '--allow-breaking',
        ], environment: environment),
        0,
      );
      expect(server.writes, [
        'DELETE /project/variables/v1',
        'POST /project/variables {"variableId":"unique()","key":"A",'
            '"secret":false,"value":"open"}',
        'DELETE /messaging/providers/mail',
        'POST /messaging/providers/resend {"providerId":"mail",'
            '"name":"mail","enabled":true,"apiKey":"hush"}',
      ]);
    });

    test('what cannot be made without a field says so', () async {
      write('settings: {webhooks: {a: {url: "https://a.com"}}}\n');
      expect(await awgen(['apply', '--yes']), 2);
      expect('$err', contains('to make it `events` is needed'));
      expect(server.writes, isEmpty);
    });

    test('a domain goes where the spec says', () async {
      server.at('/proxy/rules').addAll([
        {
          r'$id': 'r1',
          'domain': 'old.app.com',
          'type': 'redirect',
          'trigger': 'manual',
          'redirectUrl': 'https://app.com',
          'redirectStatusCode': 301,
          'deploymentResourceType': 'function',
          'deploymentResourceId': 'f',
          'deploymentVcsProviderBranch': '',
        },
        {
          r'$id': 'r2',
          'domain': 'made.by.deployment',
          'type': 'deployment',
          'trigger': 'deployment',
          'deploymentResourceType': 'site',
        },
      ]);
      write('''
settings:
  domains:
    old.app.com: {type: redirect, url: "https://app.com", statusCode: 308, site: s}
    fn.app.com: {type: function, function: f}
    api.app.com: {type: api}
''');
      expect(await awgen(['apply', '--yes', '--allow-breaking']), 0);
      expect(server.writes, [
        'PATCH /proxy/rules/r1/redirect {"url":"https://app.com",'
            '"statusCode":308,"resourceId":"s","resourceType":"site"}',
        'POST /proxy/rules/function {"domain":"fn.app.com","functionId":"f",'
            '"branch":""}',
        'POST /proxy/rules/api {"domain":"api.app.com"}',
      ]);
    });

    test('a letter comes from a file, after the mail server', () async {
      file('verify.html').writeAsStringSync('<p>{{redirect}}</p>');
      write('''
settings:
  mail:
    templates: {verification: {ru: {subject: Почта, message: {file: verify.html}}}}
    smtp: {host: smtp.a.com, port: 587, senderEmail: a@a.com, secure: tls, password: {env: P}}
''');
      expect(
        await awgen(
          [
            'apply',
            '--yes',
            '--allow-breaking',
          ],
          environment: {'P': 'hush'},
        ),
        0,
      );
      expect(server.writes, [
        'PATCH /project/smtp {"enabled":true,"host":"smtp.a.com","port":587,'
            '"secure":"tls","password":"hush","senderEmail":"a@a.com"}',
        'PATCH /project/templates/email {"templateId":"verification",'
            '"locale":"ru","subject":"Почта","message":"<p>{{redirect}}</p>"}',
      ]);
      expect('$out', isNot(contains('redirect')));
    });

    test('teams are made and named, and never deleted or told', () async {
      server.at('/teams').addAll([
        {r'$id': 'admins', 'name': 'A'},
        {r'$id': 'of-someone', 'name': 'B'},
      ]);
      write('settings: {teams: {admins: Admins, staff: {name: Staff}}}\n');
      expect(await awgen(['apply', '--yes', '--allow-delete']), 0);
      expect('$out', isNot(contains('of-someone')));
      expect(server.writes, [
        'PUT /teams/admins {"name":"Admins"}',
        'POST /teams {"teamId":"staff","name":"Staff"}',
      ]);
    });

    test('a monitor says when it raises an alert', () async {
      String rule(String method, String name, Object value) => jsonEncode({
        'method': method,
        'attribute': name,
        'values': [value],
      });
      _Json monitor(String id, List<String> rules, [_Json more = const {}]) => {
        r'$id': id,
        'type': 'usage',
        'name': id,
        'rules': rules,
        'resourceType': 'project',
        'resourceId': 'demo',
        'window': 3600,
        'cooldown': 3600,
        'enabled': true,
        'notify': ['owner'],
        'severity': 'warning',
        'escalationId': '',
        ...more,
      };
      server.at('/monitors').addAll([
        monitor('same', [rule('greaterThan', 'network.outbound', 5000000000)]),
        monitor(
          'moved',
          [
            rule('greaterThan', 'executions', 10),
            rule('equal', 'resourceType', 'function'),
            rule('equal', 'resourceId', 'send'),
          ],
          {
            'resourceType': 'function',
            'resourceId': 'send',
            'notify': <String>[],
          },
        ),
        monitor('loud', [rule('lessThan', 'users', 1)]),
        {...monitor('ping', []), 'type': 'http'},
      ]);
      write('''
settings:
  monitors:
    same: network.outbound > 5GB
    moved: executions > 10
    loud: {severity: critical, notify: [developer]}
    files: {when: storage >= 1.5MB, bucket: photos, window: 7200}
''');
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      expect(
        '$out',
        allOf(
          contains('~ monitors.moved: function send → nothing'),
          contains('+ monitors.files: name files, when storage >= 1.5MB'),
          isNot(contains('ping')),
          isNot(contains('monitors.same')),
        ),
      );
      expect(server.writes, [
        'PATCH /monitors/usage/moved '
            '${jsonEncode({
              'rules': [rule('greaterThan', 'executions', 10)],
            })}',
        'PATCH /monitors/usage/loud '
            '{"notify":["developer"],"severity":"critical"}',
        'POST /monitors/usage '
            '${jsonEncode({
              'monitorId': 'files',
              'name': 'files',
              'window': 7200,
              'rules': [
                rule('greaterThanEqual', 'storage', 1500000),
                rule('equal', 'resourceType', 'bucket'),
                rule('equal', 'resourceId', 'photos'),
              ],
            })}',
      ]);

      write('');
      expect(await awgen(['pull', '--settings']), 0, reason: '$err');
      expect(
        file('settings.yaml').readAsStringSync(),
        allOf(
          contains('when: "network.outbound > 5GB"'),
          contains('function: send'),
          contains('notify: []'),
          isNot(contains('ping')),
        ),
      );
      expect(await awgen(['check']), 0, reason: '$err');
    });

    test('a monitor that cannot be is told before', () async {
      for (final (monitor, why) in [
        ('{when: a lot}', 'a metric, one of > >= < <= and a number'),
        ('network.outbond > 1', 'Did you mean `network.outbound`?'),
        ('users > 5GB', 'a number without a unit'),
        ('storage > 5gb', 'there is no unit `gb`'),
        ('{when: users > 1, site: a}', 'only for the whole project'),
        ('{when: storage > 1, site: a, bucket: b}', 'bucket and site at once'),
        ('{when: users > 1, window: 5}', 'from 60 to 2592000 seconds'),
        ('{when: users > 1, notify: [admin]}', 'cannot be `admin`'),
      ]) {
        expect(
          await problem('settings: {monitors: {a: $monitor}}\n'),
          contains(why),
          reason: monitor,
        );
      }
      write(
        'settings: {monitors: {a: {when: {env: WHEN}, notify: {env: WHO}}}}\n',
      );
      for (final (rule, who, why) in [
        ('users > 1', 'owner,admin', 'one of: owner, developer'),
        ('nope > 1', 'owner', 'there is no metric `nope`'),
      ]) {
        expect(
          await awgen(
            ['apply', '--dry-run'],
            environment: {'WHEN': rule, 'WHO': who},
          ),
          2,
        );
        expect('$err', contains(why));
      }
    });

    test('each environment has its own values', () async {
      write('''
settings:
  platforms: {web: {dev: [localhost], prod: [app.com]}}
  auth:
    policies: {session-limit: {prod: 3}}
    mockPhones: {dev: {"+15005550100": 123456}}
  variables: {URL: {env: URL}, MODE: {dev: debug, prod: release}}
''', hasEnvironments: true);
      const environment = {
        'APPWRITE_API_KEY_DEV': 'the-key',
        'APPWRITE_API_KEY_PROD': 'the-key',
        'URL': 'common',
        'URL_PROD': 'own',
      };
      expect(
        await awgen([
          'apply',
          '--env',
          'dev',
          '--yes',
        ], environment: environment),
        0,
      );
      expect(server.writes, [
        contains('"hostname":"localhost"'),
        'POST /project/mock-phones {"number":"+15005550100","otp":"123456"}',
        allOf(contains('"secret":true'), contains('"value":"common"')),
        allOf(contains('"secret":false'), contains('"value":"debug"')),
      ]);
      server.writes.clear();
      expect(
        await awgen([
          'apply',
          '--env',
          'prod',
          '--yes',
          '--allow-breaking',
        ], environment: environment),
        0,
      );
      expect(server.writes, [
        contains('"hostname":"app.com"'),
        'PATCH /project/policies/session-limit {"total":3}',
        contains('"value":"own"'),
        contains('"value":"release"'),
      ]);
    });

    test('an entry can be for one environment alone', () async {
      write('''
settings:
  webhooks:
    crm:
      url: {prod: "https://a.com"}
      events: {prod: [users.*.create]}
''', hasEnvironments: true);
      const environment = {
        'APPWRITE_API_KEY_DEV': 'the-key',
        'APPWRITE_API_KEY_PROD': 'the-key',
      };
      expect(
        await awgen([
          'apply',
          '--env',
          'dev',
          '--yes',
        ], environment: environment),
        0,
        reason: '$err',
      );
      expect(server.writes, isEmpty);
      expect(
        await awgen([
          'apply',
          '--env',
          'prod',
          '--yes',
        ], environment: environment),
        0,
        reason: '$err',
      );
      expect(server.writes, [contains('"url":"https://a.com"')]);
    });

    test('a variable that is not set stops a change, not a look', () async {
      write('settings: {auth: {policies: {session-limit: {env: LIMIT}}}}\n');
      expect(await awgen(['apply', '--yes']), 2);
      expect('$err', contains('is read from `LIMIT`, which is not set'));
      expect(await awgen(['apply', '--dry-run']), 0, reason: '$err');
      expect(
        '$out',
        contains(
          'Not compared: `auth.policies.session-limit` is read from '
          '`LIMIT`, which is not set.',
        ),
      );
      expect(await awgen(['check']), 0, reason: '$err');
      expect('$out', contains('Not compared: `auth.policies.session-limit`'));
      expect(server.writes, isEmpty);
    });

    test('--only looks at one part', () async {
      write('settings: {auth: {policies: {session-limit: 3}}}\n');
      expect(await awgen(['apply', '--only', 'schema', '--dry-run']), 2);
      expect('$err', contains('The spec has no `schema`'));
      expect(await awgen(['apply', '--only', 'settings', '--dry-run']), 0);
    });
  });

  test('check compares the project with the settings', () async {
    write('settings: {auth: {policies: {session-limit: 3}}}\n');
    expect(await awgen(['check']), 1);
    expect(
      '$err',
      contains(
        'auth.policies.session-limit: total 10 on the server, 3 in the spec',
      ),
    );
    write('settings: {auth: {policies: {session-limit: 10}}}\n');
    expect(await awgen(['check']), 0);
    expect('$out', 'The project is set up as the spec says\n');
  });

  test(
    'pull --settings writes what apply finds nothing to change in',
    () async {
      server.project['prefs'] = {'env': 'x', 'a b': <String>[]};
      server.project.addAll({'smtpHost': 'smtp.a.com', 'smtpUsername': 'u'});
      server.at('/project/platforms').addAll([
        {r'$id': '1', 'type': 'web', 'name': 'app.com', 'hostname': 'app.com'},
        {
          r'$id': '2',
          'type': 'android',
          'name': 'App: one',
          'applicationId': 'com.a',
          'fingerprints': ['AA:BB'],
        },
      ]);
      server.at('/project/mock-phones').add({
        'number': '+15005550100',
        'otp': '012345',
      });
      server.at('/project/variables').addAll([
        {r'$id': '1', 'key': 'OPEN', 'value': '1', 'secret': false},
        {r'$id': '2', 'key': 'HIDDEN', 'value': '', 'secret': true},
      ]);
      server.at('/messaging/providers').add({
        r'$id': 'my-sms',
        'name': 'Sms',
        'provider': 'twilio',
        'type': 'sms',
        'enabled': true,
        'credentials': {'accountSid': 's'},
        'options': {'from': '+15005550006'},
      });
      server.at('/project/templates/email').add({
        'templateId': 'recovery',
        'locale': 'en',
        'subject': 'S',
        'message': '<p>\n  "a": b\n</p>',
      });
      server.at('/project/keys').add({
        r'$id': 'own',
        'name': 'awgen',
        'scopes': <String>[],
        'secret': 'the-key',
      });
      write('');
      expect(await awgen(['pull', '--settings']), 0, reason: '$err');
      final written = file('settings.yaml').readAsStringSync();
      expect(
        written,
        allOf([
          contains('  web:\n    - app.com\n'),
          contains('"+15005550100": "012345"'),
          contains('OPEN: "1"'),
          contains('value: {env: HIDDEN}'),
          contains('authToken: {env: MY_SMS_AUTH_TOKEN}'),
          contains('password: {env: SMTP_PASSWORD}'),
          contains('clientSecret: {env: GITHUB_CLIENT_SECRET}'),
          isNot(contains('google')),
          isNot(contains('own:')),
        ]),
      );
      expect('$out', contains('MY_SMS_AUTH_TOKEN'));
      expect(
        file('appwrite_typed.yaml').readAsStringSync(),
        contains('project: demo\nsettings: settings.yaml\n'),
      );
      expect(await awgen(['check']), 0, reason: '$err');
      expect(await awgen(['pull', '--settings']), 2);
      expect('$err', contains('The spec has `settings` already'));

      // The same settings for a spec in JSON.
      const spec = 'appwrite_typed.json';
      write('');
      file(spec).writeAsStringSync(
        yamlToJson(file('appwrite_typed.yaml').readAsStringSync()),
      );
      expect(
        await awgen(['pull', '--settings'], spec: spec),
        0,
        reason: '$err',
      );
      expect(jsonDecode(file('settings.json').readAsStringSync()), {
        r'$schema': r'./appwrite_typed.schema.json#/$defs/settings',
        ...loadYaml(written) as YamlMap,
      });
      expect(
        file(spec).readAsStringSync(),
        contains('"project": "demo",\n  "settings": "settings.json",\n'),
      );
      expect(await awgen(['check'], spec: spec), 0, reason: '$err');
      expect(server.writes, isEmpty);
    },
  );

  test('every section has a place of its own', () {
    final names = [for (final section in settingsSections) section.name];
    expect(names.toSet(), hasLength(names.length));
    expect(names.toSet().intersection(cloudSections), isEmpty);
    expect(oauth2Providers, hasLength(68));
    for (final MapEntry(key: id, value: fields) in oauth2Providers.entries) {
      expect(
        fields.values.where((field) => field.isSecret),
        hasLength(1),
        reason: id,
      );
    }
  });
}
