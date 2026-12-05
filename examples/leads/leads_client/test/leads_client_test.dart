import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:leads_client/leads_client.dart';
import 'package:mocktail/mocktail.dart';

class _MockTablesDB extends Mock implements TablesDB {}

class _MockRealtime extends Mock implements Realtime {}

Map<String, dynamic> _leadMap({
  String id = 'lead-1',
  Object? messengers =
      '[{"type":"telegram","value":"@ann","crm":7},'
      '{"type":"signal","value":"+1","note":"evenings","default":true}]',
  Object? settings =
      '{"channels":["email"],"address":{"city":"Riga","postal_code":"LV-1"},'
      '"theme":"dark"}',
  Object? labels = '["hot","b2b"]',
  Object? website = 'https://example.com/a?b=1',
  Object? callLength = 90,
}) => {
  r'$id': id,
  r'$sequence': '1',
  r'$tableId': 'leads',
  r'$databaseId': 'db',
  r'$createdAt': '2026-11-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-11-02T10:00:00.000+00:00',
  r'$permissions': <String>[],
  'name': 'Ann',
  'messengers': messengers,
  'settings': settings,
  'labels': labels,
  'website': website,
  'callLength': callLength,
};

void main() {
  late _MockTablesDB tablesDB;
  late LeadsClient client;

  setUp(() {
    tablesDB = _MockTablesDB();
    client = LeadsClient(
      tablesDB: tablesDB,
      databaseId: 'db',
      realtime: _MockRealtime(),
    );
  });

  void stubGet(Map<String, dynamic> row) => when(
    () => tablesDB.getRow(
      databaseId: 'db',
      tableId: 'leads',
      rowId: 'lead-1',
      queries: any(named: 'queries'),
    ),
  ).thenAnswer((_) async => Row.fromMap(row));

  Future<Either<GetLeadException, LeadDocument>> get() =>
      client.getLead(leadId: const LeadId('lead-1')).run();

  group('a row is read', () {
    test('with its JSON as objects, its address as a Uri and its number as '
        'a Duration', () async {
      // Arrange
      stubGet(_leadMap());

      // Act
      final lead = (await get()).getOrElse((l) => fail('unexpected $l'));

      // Assert
      final contacts = lead.messengers.getOrElse(() => fail('no contacts'));
      expect(contacts, hasLength(2));
      expect(contacts.first.type, const KnownValue(LeadContactType.telegram));
      expect(contacts.first.value, '@ann');
      expect(contacts.first.note, const Option<String>.none());
      expect(contacts.first.isDefault, isFalse);
      expect(contacts.last.note, const Option.of('evenings'));
      expect(contacts.last.isDefault, isTrue, reason: 'the key `default`');
      final settings = lead.settings.getOrElse(() => fail('no settings'));
      expect(settings.notify, isTrue, reason: 'the default of the spec');
      expect(settings.channels, ['email']);
      expect(
        settings.address.map((it) => (it.city, it.postalCode)),
        const Option.of(('Riga', Option.of('LV-1'))),
      );
      expect(lead.labels, ['hot', 'b2b']);
      expect(lead.website, Option.of(Uri.parse('https://example.com/a?b=1')));
      expect(lead.callLength, const Duration(seconds: 90));
    });

    test('keeping what this build does not know: a value of an enum and '
        'the keys the spec does not list', () async {
      // Arrange
      stubGet(_leadMap());

      // Act
      final lead = (await get()).getOrElse((l) => fail('unexpected $l'));

      // Assert
      final contacts = lead.messengers.toNullable()!;
      expect(contacts.last.type, const UnknownValue<LeadContactType>('signal'));
      expect(contacts.first.unknownKeys, {'crm': 7});
      expect(lead.settings.toNullable()!.unknownKeys, {'theme': 'dark'});
    });

    test('without the optional columns', () async {
      // Arrange
      stubGet(
        _leadMap(messengers: null, settings: null, website: null)
          ..remove('callLength'),
      );

      // Act
      final lead = (await get()).getOrElse((l) => fail('unexpected $l'));

      // Assert
      expect(lead.messengers, const Option<List<LeadContact>>.none());
      expect(lead.settings, const Option<LeadSettings>.none());
      expect(lead.website, const Option<Uri>.none());
      expect(lead.callLength, Duration.zero);
    });

    test('with an empty list, which is not the same as no value', () async {
      // Arrange
      stubGet(_leadMap(messengers: '[]'));

      // Act
      final lead = (await get()).getOrElse((l) => fail('unexpected $l'));

      // Assert
      expect(lead.messengers.map((it) => it.length), const Option.of(0));
    });

    for (final (what, row) in [
      ('text that is not JSON', _leadMap(messengers: 'telegram: @ann')),
      ('empty text', _leadMap(messengers: '')),
      ('an object where a list is kept', _leadMap(messengers: '{"a":1}')),
      ('a list where an object is kept', _leadMap(settings: '[1]')),
      (
        'an object without a required key',
        _leadMap(messengers: '[{"type":"telegram"}]'),
      ),
      ('a list of something else', _leadMap(messengers: '[1, 2]')),
      (
        'a nested object that does not fit',
        _leadMap(settings: '{"address":{}}'),
      ),
      ('an address that is not one', _leadMap(website: 'http://[bad')),
      ('a length that is not a whole number', _leadMap(callLength: 1.5)),
    ]) {
      test('as one that did not decode when it holds $what', () async {
        // Arrange
        stubGet(row);

        // Act
        final result = await get();

        // Assert
        expect(
          result.getLeft().toNullable(),
          isA<GetLeadMalformedRow>()
              .having((it) => it.failure.itemId, 'itemId', 'lead-1')
              .having((it) => it, 'shared', isA<MalformedFailure>()),
        );
      });
    }

    test('in a page next to the rows that did not decode', () async {
      // Arrange
      when(
        () => tablesDB.listRows(
          databaseId: 'db',
          tableId: 'leads',
          queries: any(named: 'queries'),
          total: any(named: 'total'),
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer(
        (_) async => RowList.fromMap({
          'total': 2,
          'rows': [
            _leadMap(),
            _leadMap(id: 'lead-2', messengers: 'oops'),
          ],
        }),
      );

      // Act
      final page = (await client.getLeads().run()).getOrElse(
        (l) => fail('unexpected $l'),
      );

      // Assert
      expect(page.items.map((it) => it.id), [const LeadId('lead-1')]);
      expect(page.failures.map((it) => it.itemId), ['lead-2']);
    });
  });

  group('a row is written', () {
    Map<String, dynamic> captured(Invocation invocation) =>
        invocation.namedArguments[#data] as Map<String, dynamic>;

    test('with its JSON as text, its Uri as an address and its Duration as '
        'a count of the unit of the column', () async {
      // Arrange
      late Map<String, dynamic> data;
      when(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'leads',
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((invocation) async {
        data = captured(invocation);
        return Row.fromMap(_leadMap());
      });

      // Act
      final result = await client
          .createLead(
            payload: LeadCreatePayload(
              name: 'Ann',
              labels: const ['hot'],
              messengers: const Some([
                LeadContact(
                  type: KnownValue(LeadContactType.whatsapp),
                  value: '+371',
                ),
              ]),
              settings: const Some(
                LeadSettings(
                  notify: false,
                  address: Some(LeadAddress(city: 'Riga')),
                ),
              ),
              website: Some(Uri.parse('https://example.com')),
              callLength: const Duration(minutes: 2, milliseconds: 900),
            ),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(data.keys, {
        'name', 'labels', 'messengers', 'settings', 'website', 'callLength', //
      });
      expect(data['labels'], '["hot"]');
      expect(jsonDecode(data['messengers'] as String), [
        {'type': 'whatsapp', 'value': '+371', 'default': false},
      ]);
      expect(jsonDecode(data['settings'] as String), {
        'notify': false,
        'channels': <String>[],
        'address': {'city': 'Riga'},
      });
      expect(data['website'], 'https://example.com');
      // What is less than a second is dropped.
      expect(data['callLength'], 120);
    });

    test('back as it was read: what this build does not know is not '
        'lost', () async {
      // Arrange
      stubGet(_leadMap());
      final lead = (await get()).getOrElse((l) => fail('unexpected $l'));
      late Map<String, dynamic> data;
      when(
        () => tablesDB.updateRow(
          databaseId: 'db',
          tableId: 'leads',
          rowId: 'lead-1',
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((invocation) async {
        data = captured(invocation);
        return Row.fromMap(_leadMap());
      });
      final contacts = lead.messengers.toNullable()!;

      // Act
      await client
          .updateLead(
            leadId: lead.id,
            payload: LeadUpdatePayload(
              messengers: Some(
                Some([contacts.first.copyWith(value: '@new'), contacts.last]),
              ),
              settings: Some(lead.settings),
            ),
          )
          .run();

      // Assert
      expect(data.keys, {'messengers', 'settings'});
      expect(jsonDecode(data['messengers'] as String), [
        // A key with a default is written even when it was not there.
        {'type': 'telegram', 'value': '@new', 'default': false, 'crm': 7},
        {'type': 'signal', 'value': '+1', 'note': 'evenings', 'default': true},
      ]);
      expect(
        jsonDecode(data['settings'] as String),
        containsPair('theme', 'dark'),
      );
    });

    test('clearing a column, changing another, leaving the rest', () {
      // Act
      final data = const LeadUpdatePayload(
        messengers: Some(None()),
        website: Some(None()),
        callLength: Some(Duration(hours: 1)),
      ).toData();

      // Assert
      expect(data, {'messengers': null, 'website': null, 'callLength': 3600});
    });
  });

  group('filters', () {
    test('take the Dart type of the column', () {
      expect(
        [
          LeadFields.callLength.greaterThan(const Duration(minutes: 1)),
          LeadFields.callLength.between(
            Duration.zero,
            const Duration(milliseconds: 2500),
          ),
          LeadFields.website.equal(Uri.parse('https://example.com')),
          LeadFields.website.startsWith('https://'),
          LeadFields.messengers.isNull(),
          LeadFields.settings.isNotNull(),
        ].map((it) => it.toQuery().toNullable()),
        [
          Query.greaterThan('callLength', 60),
          Query.between('callLength', 0, 2),
          Query.equal('website', 'https://example.com'),
          Query.startsWith('website', 'https://'),
          Query.isNull('messengers'),
          Query.isNotNull('settings'),
        ],
      );
    });

    test('sort by a column read as another type', () {
      expect(
        [
          LeadFields.callLength.desc,
          LeadFields.website.asc,
        ].map((it) => it.toQuery()),
        [Query.orderDesc('callLength'), Query.orderAsc('website')],
      );
    });
  });

  test('an unknown type of a contact is reported without its value', () async {
    // Arrange
    final lines = <String>[];
    const hidden =
        '? LeadsClient.getLead(table leads, lead-1) unknown value: '
        'LeadContact.type (value not shown)';
    final observed = LeadsClient(
      tablesDB: tablesDB,
      databaseId: 'db',
      realtime: _MockRealtime(),
      observer: Some(LineObserver(lines.add)),
    );
    stubGet(_leadMap());

    // Act
    final lead = (await observed.getLead(leadId: const LeadId('lead-1')).run())
        .getOrElse((l) => fail('unexpected $l'));

    // Assert
    expect(lead.unknownValues, const [
      UnknownEnumValue(
        source: 'LeadContact.type',
        raw: 'signal',
        origin: EnumOrigin.struct,
      ),
    ]);
    expect(
      lines.where((line) => line.startsWith('?')),
      [hidden],
    );
  });
}
