import 'package:appwrite_typed_gen/src/schema_import.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';

/// The settings of a project as a spec has them, and what to tell of them.
typedef ImportedSettings = ({String yaml, List<String> notes});

/// Writes what the server of [api] has as the `settings` of a spec.
///
/// Secrets are not in it: the server does not give them, and each is named
/// as a variable to read it from. Of the OAuth2 providers only the ones in
/// use are there, and no teams: most are made by the people of the app.
Future<ImportedSettings> importSettings(AppwriteApi api) async {
  final reader = SettingsReader(api);
  final root = <String, Object>{};
  final notes = <String>[];
  for (final section in settingsSections) {
    if (const {'teams'}.contains(section.name)) continue;
    final List<ServerSetting> items;
    try {
      items = await section.read(reader);
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope) rethrow;
      notes.add('`${section.name}` is left out: ${refusal.message}');
      continue;
    }
    final written = <String, Object>{};
    final listed = <Object>[];
    for (final item in items) {
      if (!_isInUse(section, item)) continue;
      if (section.known?.contains(item.id) == false) {
        notes.add(
          '`${section.placeOf(item.id)}` is left out: awgen does not know it.',
        );
        continue;
      }
      if (item.kind == ownKeyKind) continue;
      final fields = section.fieldsOf(item.id, item.kind);
      final values = <String, Object>{
        'type': ?section.kinds == null ? null : item.kind,
        for (final field in fields.values)
          if (section.isHidden(field, item))
            field.name: {
              'env': _variableOf(section, item.id, field.name),
            }
          else if (item.values[field.name] case final Object value
              when section.name == 'auth.policies' ||
                  // Told nothing, a monitor writes to the owners.
                  field.name == 'notify' ||
                  // Nothing is what goes without saying.
                  (value != '' && !(value is List && value.isEmpty)))
            field.name: value,
      };
      // Not every webhook has one, and the server does not tell.
      if (section.name == 'webhooks') {
        values.remove('secret');
        if (!values.containsKey('authUsername')) values.remove('authPassword');
      }
      if ((section.name == 'mail.smtp' || item.kind == 'smtp') &&
          !values.containsKey('username')) {
        values.remove('password');
      }
      final short = section.shortField(item.id);
      final value = section.bareField != null
          ? values[section.bareField]
          : short != null &&
                (values.length == 1 ||
                    // What a variable is not without saying.
                    section.name == 'variables' &&
                        values['secret'] == false &&
                        values.length == 2)
          ? values[short]
          : values;
      if (value == null) continue;
      if (section.isSingle) {
        _put(root, section.name, value);
      } else if (section.isListed) {
        listed.add(
          values['name'] == item.id && values.length == 1
              ? item.id
              : {'id': item.id, ...values},
        );
      } else if (section.isNested) {
        final [outer, inner] = item.id.split('/');
        (written.putIfAbsent(outer, () => <String, Object>{})
                as Map<String, Object>)[inner] =
            value;
      } else {
        written[item.id] = value;
      }
    }
    if (written.isNotEmpty) _put(root, section.name, written);
    if (listed.isNotEmpty) _put(root, section.name, listed);
  }
  final out = StringBuffer();
  _write(out, root, '');
  return (yaml: '$out', notes: notes);
}

/// Whether [item] says anything a spec needs to say.
bool _isInUse(SettingsSection section, ServerSetting item) =>
    switch (section.name) {
      'auth.oauth2' =>
        item.values['enabled'] == true || item.values['nativeEnabled'] == true,
      'mail.smtp' => (item.values['host'] ?? '') != '',
      'project.labels' => (item.values['labels'] as List?)?.isNotEmpty ?? false,
      'project.prefs' => (item.values['prefs'] as Map?)?.isNotEmpty ?? false,
      _ => true,
    };

/// A name for the variable with [field] of [id].
String _variableOf(SettingsSection section, String id, String field) {
  if (section.name == 'variables') return id;
  String upper(String text) => text
      .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .replaceAll(RegExp('[^A-Za-z0-9]+'), '_')
      .toUpperCase();
  final owner = switch (section.name) {
    'mail.smtp' => 'smtp',
    'webhooks' => 'webhook_$id',
    _ => id,
  };
  final name = '${upper(owner)}_${upper(field)}';
  return RegExp('^[0-9]').hasMatch(name) ? '_$name' : name;
}

/// Puts [value] into [root] at [path], such as `auth.policies`.
void _put(Map<String, Object> root, String path, Object value) {
  final parts = path.split('.');
  var at = root;
  for (final part in parts.take(parts.length - 1)) {
    at = at.putIfAbsent(part, () => <String, Object>{}) as Map<String, Object>;
  }
  at[parts.last] = value;
}

void _write(StringSink out, Map<String, Object?> map, String indent) {
  for (final MapEntry(:key, :value) in map.entries) {
    out.write('$indent${yamlScalar(key)}:');
    _value(out, value, indent);
  }
}

void _value(StringSink out, Object? value, String indent) {
  switch (value) {
    case null:
      out.writeln(' null');
    case {'env': final String name} when value.length == 1:
      out.writeln(' {env: $name}');
    case final Map<dynamic, dynamic> map when map.isEmpty:
      out.writeln(' {}');
    case final Map<dynamic, dynamic> map:
      out.writeln();
      _write(out, map.cast(), '$indent  ');
    case final List<dynamic> list when list.isEmpty:
      out.writeln(' []');
    case final List<dynamic> list:
      out.writeln();
      for (final item in list) {
        final inner = StringBuffer();
        _value(inner, item, '$indent  ');
        final text = '$inner';
        // The first line of a mapping goes next to the dash.
        out.write(
          item is Map && item.isNotEmpty && text.startsWith('\n')
              ? '$indent  - ${text.substring(1).trimLeft()}'
              : '$indent  -$text',
        );
      }
    case final Object one:
      out.writeln(' ${yamlScalar(one)}');
  }
}
