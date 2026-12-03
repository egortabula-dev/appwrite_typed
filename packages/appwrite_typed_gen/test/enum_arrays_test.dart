import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

Map<String, String> _generate({
  String where = r'roles containsAny $roles',
  List<String> arrays = const ['roles'],
  List<String> single = const [],
}) {
  String column(String key, {required bool isArray}) =>
      '{"key": "$key", "type": "string", "format": "enum", '
      '"elements": ["admin", "super-user"], "required": false, '
      '"array": $isArray}';
  final columns = [
    for (final key in arrays) column(key, isArray: true),
    for (final key in single) column(key, isArray: false),
  ];
  return generate(
    Spec.fromYaml('''
appwrite: "2.7"
package: {name: members_client}
tables:
  members:
    queries:
      getSome:
        where: ['$where']
'''),
    Snapshot.fromJson(
      r'{"appwrite": "2.7", "tables": [{"$id": "members", '
      '"columns": [${columns.join(', ')}]}]}',
    ),
  );
}

void main() {
  test('an array of an enum is read and written as a list of `EnumValue`, '
      'so that a write keeps the values the package does not know', () {
    final files = _generate();

    expect(
      files['lib/src/models/member_document.dart'],
      contains('final List<EnumValue<MemberRole>> roles;'),
    );
    for (final (payload, type) in [
      ('create', 'List<EnumValue<MemberRole>>'),
      ('update', 'Option<List<EnumValue<MemberRole>>>'),
    ]) {
      expect(
        files['lib/src/models/member_${payload}_payload.dart'],
        allOf(contains('final $type roles;'), contains('EnumValueMapper()')),
      );
    }
  });

  test('a column of one value is still written as the enum itself', () {
    final payload = _generate(
      where: 'role == admin',
      arrays: [],
      single: ['role'],
    )['lib/src/models/member_create_payload.dart']!;

    expect(payload, contains('final Option<MemberRole> role;'));
    expect(payload, isNot(contains('EnumValueMapper()')));
  });

  test('filters take the enum itself, as a parameter and as a literal', () {
    expect(
      _generate()['lib/src/members_client.dart'],
      contains('required List<MemberRole> roles,'),
    );
    expect(
      _generate(
        where: 'roles containsAll [admin, super-user]',
      )['lib/src/members_client.dart']!.replaceAll(RegExp(r'\s'), ''),
      contains('roles.containsAll([MemberRole.admin,MemberRole.superUser'),
    );
    expect(
      () => _generate(where: 'roles contains owner'),
      throwsA(
        isA<GenerationException>().having(
          (e) => e.message,
          'message',
          contains('`owner` is not one of admin, super-user'),
        ),
      ),
    );
  });

  group('the enum keeps the name of the column when the singular is', () {
    test('the enum of another column', () {
      final files = _generate(single: ['role']);

      expect(
        files.keys,
        containsAll([
          'lib/src/models/member_role.dart',
          'lib/src/models/member_roles.dart',
        ]),
      );
    });

    test('another class of the table', () {
      final files = _generate(
        where: r'documents contains $document',
        arrays: ['documents'],
      );

      expect(
        files['lib/src/models/member_documents.dart'],
        contains('enum MemberDocuments'),
      );
    });
  });
}
