import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _empty = Snapshot(appwrite: '2.7', tables: []);

Map<String, String> _generate(String messaging) => generate(
  Spec.fromYaml(
    'appwrite: "2.7"\npackage: {name: push_client}\nmessaging:\n$messaging',
  ),
  _empty,
);

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.message,
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('messaging topics', () {
    test('become an enum of their ids', () {
      final topics = _generate(
        '  topics: [news, promo-2026, 2fa]\n',
      )['lib/src/models/messaging_topic.dart']!;

      expect(topics, contains('enum MessagingTopic {'));
      expect(topics, contains("news('news')"));
      expect(topics, contains("promo2026('promo-2026')"));
      expect(topics, contains("value2fa('2fa');"));
      expect(topics, contains('final String id;'));
    });

    test('one named as a member of the enum gets a name of its own', () {
      final topics = _generate(
        '  topics: [id, name]\n',
      )['lib/src/models/messaging_topic.dart']!;

      expect(topics, contains("idValue('id')"));
      expect(topics, contains("nameValue('name');"));
    });

    test('one named as the lookup of the enum gets a name of its own', () {
      final topics = _generate(
        '  topics: [of]\n',
      )['lib/src/models/messaging_topic.dart']!;

      expect(topics, contains("ofValue('of');"));
    });

    test('get a client that subscribes a target and removes the '
        'subscription by the same two', () {
      final client = _squashed(
        _generate('  topics: [news]\n')['lib/src/messaging_client.dart']!,
      );

      expect(
        client,
        contains(
          'TaskEither<SubscribeToTopicException,SubscriberId>subscribe({'
          'requiredMessagingTopictopic,requiredTargetIdtargetId,})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<UnsubscribeFromTopicException,Unit>unsubscribe({'
          'requiredMessagingTopictopic,requiredTargetIdtargetId,})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<UnsubscribeFromTopicException,Unit>removeSubscriber({'
          'requiredMessagingTopictopic,requiredSubscriberIdsubscriberId,})',
        ),
      );
      expect(
        client,
        contains('_topics.subscribe(topicId:topic.id,targetId:targetId)'),
      );
    });

    test('have every call observed with its topic and limited in time '
        'once', () {
      final client = _squashed(
        _generate('  topics: [news]\n')['lib/src/messaging_client.dart']!,
      );

      expect('.observed('.allMatches(client), hasLength(3));
      expect(
        client,
        contains('.timedOut(_timeout,SubscribeToTopicTimedOut.new)'),
      );
      expect(
        '.timedOut(_timeout,UnsubscribeFromTopicTimedOut.new)'.allMatches(
          client,
        ),
        hasLength(2),
      );
      expect(
        client,
        contains(
          "ClientCall(client:'MessagingClient',method:'subscribe',"
          'targetKind:CallTargetKind.messaging,target:topic.id,'
          'itemId:Some(targetId.value),)',
        ),
      );
      expect(client, contains('this._observer=constOption.none(),'));
    });

    test('are exported by the package, which needs nothing else', () {
      final files = _generate('  topics: [news]\n');

      expect(
        files['lib/push_client.dart'],
        allOf(
          contains("export 'src/messaging_client.dart';"),
          contains("export 'src/models/models.dart';"),
        ),
      );
      expect(
        files['lib/src/models/models.dart'],
        contains("export 'messaging_topic.dart';"),
      );
    });

    test('live next to tables, buckets and auth in one package', () {
      final files = generate(
        Spec.fromYaml('''
appwrite: "2.7"
packages:
  app_client:
    auth:
      methods: [anonymous]
      features: [push]
    messaging:
      topics: [news]
'''),
        _empty,
      );

      expect(files.keys, contains('lib/src/auth_client.dart'));
      expect(files.keys, contains('lib/src/messaging_client.dart'));
    });
  });

  group('kinds of push', () {
    test('become a sealed class with one class a kind, read from text', () {
      final push = _squashed(
        _generate(
          '  topics: [news]\n'
          '  push:\n'
          '    newComment:\n'
          '      postId: string\n'
          '      count: int\n'
          '      ratio: {type: double, optional: true}\n'
          '      seen: bool\n'
          '      channel: {type: enum, values: [inbox, banner]}\n'
          '    ping:\n',
        )['lib/src/models/push_data.dart']!,
      );

      expect(push, contains('sealedclassPushData{'));
      expect(
        push,
        contains(
          "switch(data['type']){'newComment'=>NewCommentPush._from(data),"
          "'ping'=>PingPush._from(data),_=>constOption.none(),}",
        ),
      );
      expect(
        push,
        contains(
          'constNewCommentPush({requiredthis.postId,requiredthis.count,'
          'requiredthis.seen,requiredthis.channel,'
          'this.ratio=constOption.none(),});',
        ),
      );
      expect(push, contains('finalOption<double>ratio;'));
      expect(push, contains(r"'count':'$count',"));
      expect(push, contains("'channel':channel.value,"));
      expect(push, contains(r"channel:$(_enum(data['channel'],"));
      expect(push, contains(r"ratio:$(_optional(data['ratio'],_double)),"));
      expect(push, contains('enumNewCommentPushChannelimplements_PushValue{'));
      expect(push, contains('Option.of(constPingPush())'));
      expect(push, contains('Option<bool>_bool('));
    });

    test('a package without them has none', () {
      final files = _generate('  topics: [news]\n');

      expect(files.keys, isNot(contains('lib/src/models/push_data.dart')));
    });

    test('the topics can be found by their ids', () {
      final topics = _generate(
        '  topics: [news]\n',
      )['lib/src/models/messaging_topic.dart']!;

      expect(
        _squashed(topics),
        contains('staticOption<MessagingTopic>of(Stringid)'),
      );
    });
  });

  group('on a server', () {
    Map<String, String> server(String messaging) => generate(
      Spec.fromYaml(
        'appwrite: "2.7"\n'
        'package: {name: push_server, target: server}\n'
        'messaging:\n$messaging',
      ),
      _empty,
    );

    test('needs no topics: messages go to users and targets', () {
      // Act
      final files = server('  push:\n    new_lead: {leadId: string}\n');

      // Assert
      expect(
        files.keys,
        isNot(contains('lib/src/models/messaging_topic.dart')),
      );
      final client = _squashed(files['lib/src/project_messaging_client.dart']!);
      expect(client, isNot(contains('MessagingTopic')));
      expect(client, isNot(contains('_topics')));
      expect(client, isNot(contains('getTopics(')));
      expect(client, contains('sendPush({'));
      expect(client, contains('topics:const[],'));
    });

    test('still refuses an empty list of topics', () {
      expect(() => server('  topics: []\n'), _fails('leave it out'));
    });
  });

  group('a kind of push in snake_case', () {
    test('keeps its name as the type of the data', () {
      // Act
      final push = _squashed(
        _generate(
          '  topics: [n]\n  push:\n    new_lead: {leadId: string}\n',
        )['lib/src/models/push_data.dart']!,
      );

      // Assert
      expect(push, contains('finalclassNewLeadPushextendsPushData'));
      expect(push, contains("'type':'new_lead'"));
      expect(push, contains("'new_lead'=>NewLeadPush._from(data),"));
    });

    test('is refused next to the same kind in lowerCamelCase', () {
      expect(
        () => _generate(
          '  topics: [n]\n  push:\n    new_lead: {}\n    newLead: {}\n',
        ),
        _fails('come to one class in Dart, `NewLeadPush`'),
      );
    });
  });

  group('a `messaging` section is rejected when', () {
    test('a kind of push is not lowerCamelCase', () {
      expect(
        () => _generate('  topics: [n]\n  push:\n    NewComment: {}\n'),
        _fails('a kind of push is named in lowerCamelCase'),
      );
    });

    test('a value of a push takes a name the classes use', () {
      expect(
        () => _generate('  topics: [n]\n  push:\n    a: {type: string}\n'),
        _fails('`type` is taken'),
      );
      expect(
        () => _generate('  topics: [n]\n  push:\n    a: {toData: int}\n'),
        _fails('`toData` is taken'),
      );
    });

    test('a value of a push has a type it cannot have', () {
      expect(
        () => _generate('  topics: [n]\n  push:\n    a: {b: datetime}\n'),
        _fails('unknown type `datetime`'),
      );
      expect(
        () => _generate(
          '  topics: [n]\n  push:\n    a: {b: {type: string, values: [x]}}\n',
        ),
        _fails('`values` lists the values of an `enum`'),
      );
      expect(
        () => _generate(
          '  topics: [n]\n  push:\n    a: {b: {type: int, optional: 1}}\n',
        ),
        _fails('`optional` is `true` or `false`'),
      );
    });

    test('it lists no kinds of push', () {
      expect(
        () => _generate('  topics: [n]\n  push: {}\n'),
        _fails('`messaging.push` lists the kinds of push; it is empty.'),
      );
    });

    test('it lists no topics', () {
      expect(() => _generate('  topics: []\n'), _fails('needs `topics`'));
      expect(() => _generate('  {}\n'), _fails('needs `topics`'));
    });

    test('a topic is not an id', () {
      expect(
        () => _generate('  topics: [news, "my topic"]\n'),
        _fails('`my topic` is not the id of a topic'),
      );
      expect(
        () => _generate('  topics: [_hidden]\n'),
        _fails('is not the id of a topic'),
      );
    });

    test('a topic is not text', () {
      expect(
        () => _generate('  topics: [news, 2026]\n'),
        _fails('must be text, but is a number'),
      );
      expect(
        () => _generate('  topics: [true]\n'),
        _fails('must be text'),
      );
    });

    test('a topic is listed twice', () {
      expect(
        () => _generate('  topics: [news, promo, news]\n'),
        _fails('lists `news` twice'),
      );
    });

    test('two topics come to one name in Dart', () {
      expect(
        () => _generate('  topics: [in-progress, in_progress]\n'),
        _fails(
          '`in-progress` and `in_progress` come to one name in Dart, '
          '`inProgress`',
        ),
      );
      expect(
        () => _generate('  topics: [id, id-value]\n'),
        _fails('`id` and `id-value` come to one name in Dart, `idValue`'),
      );
    });

    test('it has a key the spec does not know', () {
      expect(
        () => _generate('  topics: [news]\n  topic: [promo]\n'),
        _fails('`messaging`: unknown key `topic`'),
      );
    });

    test('it stands next to `packages`', () {
      expect(
        () => Spec.fromYaml(
          'appwrite: "2.7"\npackages:\n  a: {messaging: {topics: [n]}}\n'
          'messaging: {topics: [n]}\n',
        ),
        _fails('unknown key `messaging`'),
      );
    });
  });
}
