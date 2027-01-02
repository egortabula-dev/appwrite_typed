import 'package:appwrite_typed_gen/src/settings_kinds.dart';

typedef _Json = Map<String, Object?>;

/// The `settings` of `spec.schema.json`, made from what the generator reads.
Map<String, Object?> settingsJsonSchema() {
  final root = <String, Object?>{};
  for (final section in settingsSections) {
    final parts = section.name.split('.');
    var at = root;
    for (final part in parts.take(parts.length - 1)) {
      final group =
          at.putIfAbsent(part, () => _object(<String, Object?>{}))! as _Json;
      at = group['properties']! as _Json;
    }
    at[parts.last] = {
      'description': _descriptions[section.name],
      ..._section(section),
    };
  }
  return {
    'type': 'object',
    'additionalProperties': false,
    'description':
        'How the project is to be set up. What is not written is not touched.',
    'properties': {
      r'$schema': {
        'type': 'string',
        'description':
            'The JSON schema an editor checks this file with, when it is a '
            'file of its own. awgen does not read it.',
      },
      ...root,
    },
  };
}

_Json _object(_Json properties) => {
  'type': 'object',
  'additionalProperties': false,
  'properties': properties,
};

_Json _section(SettingsSection section) {
  if (section.bareField case final field?) {
    return _value(section.fieldsOf('', null)[field]!);
  }
  if (section.isSingle) return _item(section, '', null);
  if (section.isListed) {
    final item = {
      'oneOf': [
        {'type': 'string'},
        {
          ..._object({
            'id': {'type': 'string'},
            ..._properties(section.fieldsOf('', null)),
          }),
          'required': ['id'],
        },
      ],
    };
    return {
      'anyOf': [
        item,
        {'type': 'array', 'items': item},
        {
          'type': 'object',
          'description': 'For each environment.',
          'additionalProperties': {
            'anyOf': [
              item,
              {'type': 'array', 'items': item},
            ],
          },
        },
      ],
    };
  }
  final known = section.known;
  final _Json things;
  if (known != null) {
    // Most providers have the same three fields.
    final common = '${_item(sectionNamed('auth.oauth2')!, 'amazon', null)}';
    things = _object({
      for (final id in known)
        id: switch (_item(section, id, null)) {
          final item when '$item' == common => {
            r'$ref': r'#/$defs/settingsOAuth2',
          },
          final item => item,
        },
    });
  } else {
    final item = switch (section.kinds) {
      null => _item(section, '', null),
      final kinds => {
        'oneOf': [for (final kind in kinds.keys) _item(section, '', kind)],
      },
    };
    things = {'type': 'object', 'additionalProperties': item};
  }
  if (section.isNested) {
    return {'type': 'object', 'additionalProperties': things};
  }
  return section.isSplit
      ? {
          'anyOf': [
            things,
            {
              'type': 'object',
              'description': 'For each environment.',
              'additionalProperties': things,
            },
          ],
        }
      : things;
}

_Json _item(SettingsSection section, String id, String? kind) {
  final fields = section.fieldsOf(id, kind);
  final whole = {
    ..._object({
      if (kind != null) 'type': {'const': kind},
      ..._properties(fields),
    }),
    if (kind != null) 'required': ['type'],
  };
  final short = section.shortField(id);
  return short == null
      ? whole
      : {
          'anyOf': [_value(fields[short]!), whole],
        };
}

_Json _properties(Map<String, SettingField> fields) => {
  for (final field in fields.values) field.name: _value(field),
};

/// What may be under [field]: its value, `{env: NAME}` or one for each
/// environment.
_Json _value(SettingField field) {
  if (field.isSecret) return {r'$ref': r'#/$defs/settingsSecret'};
  final name = switch (field.type) {
    SettingType.text when field.allowed == null => 'settingsText',
    SettingType.integer when field.allowed == null => 'settingsInteger',
    SettingType.boolean => 'settingsBoolean',
    SettingType.texts => 'settingsTexts',
    SettingType.json => null,
    _ => '',
  };
  return switch (name) {
    null => {'type': 'object'},
    '' => {
      'anyOf': [
        {
          'enum': [
            for (final one in field.allowed!)
              if (field.type == SettingType.integer) int.parse(one) else one,
          ],
        },
        {'type': 'object'},
      ],
    },
    _ => {r'$ref': '#/\$defs/$name'},
  };
}

/// The definitions [settingsJsonSchema] refers to.
Map<String, Object?> settingsJsonValues() {
  const variable = {
    'type': 'object',
    'additionalProperties': false,
    'required': ['env'],
    'description': 'Read from a variable: NAME_<ENVIRONMENT> first, then NAME.',
    'properties': {
      'env': {'type': 'string', 'pattern': r'^[A-Za-z_][A-Za-z0-9_]*$'},
    },
  };
  _Json of(_Json value, {bool isText = false}) => {
    'anyOf': [
      value,
      variable,
      if (isText)
        {
          'type': 'object',
          'additionalProperties': false,
          'required': ['file'],
          'description': 'The text of a file, relative to the spec.',
          'properties': {
            'file': {'type': 'string'},
          },
        },
      {
        'type': 'object',
        'description': 'For each environment: {dev: ..., prod: ...}.',
        'additionalProperties': {
          'anyOf': [value, variable],
        },
      },
    ],
  };
  return {
    'settingsOAuth2': _item(sectionNamed('auth.oauth2')!, 'amazon', null),
    'settingsSecret': {
      'description': 'A secret: never written in the spec.',
      'anyOf': [
        variable,
        {'type': 'object', 'additionalProperties': variable},
      ],
    },
    'settingsText': of({
      'type': ['string', 'number'],
    }, isText: true),
    'settingsInteger': of({'type': 'integer'}),
    'settingsBoolean': of({'type': 'boolean'}),
    'settingsTexts': of({
      'type': 'array',
      'items': {'type': 'string'},
    }),
  };
}

const _complete =
    ' A written list is complete: what the server has besides '
    'goes with `--allow-delete`.';

const _descriptions = {
  'platforms.android': 'The Android apps, by application id.$_complete',
  'platforms.apple': 'The Apple apps, by bundle identifier.$_complete',
  'platforms.web': 'The sites, by host name.$_complete',
  'platforms.linux': 'The Linux apps, by package name.$_complete',
  'platforms.windows': 'The Windows apps, by identifier.$_complete',
  'auth.methods': 'Which ways to sign in are on.',
  'auth.oauth2':
      'The OAuth2 providers, with the fields named as the API names them. '
      '`false` switches one off.',
  'auth.policies': 'The policies, named as the API names them.',
  'auth.mockPhones': 'Phone numbers that take a fixed code.$_complete',
  'api.services': 'Which services answer clients. `project` stays on.',
  'api.protocols': 'Which protocols are on. `rest` stays on.',
  'keys':
      'API keys by id: changed and never created or deleted. A key is made '
      'in the console.',
  'project.labels': 'The labels of the project.',
  'project.prefs': 'The preferences of the project: any JSON.',
  'mail.smtp': 'The SMTP server of the project. `false` switches it off.',
  'mail.templates':
      'The letters, by type and language. They need `mail.smtp` to be on.',
  'variables':
      'The variables every function and site of the project gets. One from '
      '`{env: NAME}` is a secret unless `secret: false`.$_complete',
  'webhooks': 'The webhooks, by id.$_complete',
  'domains': 'The domains, by name.$_complete',
  'messaging.providers': 'The providers of messages, by id.$_complete',
  'messaging.topics': 'The topics, by id.$_complete',
  'teams':
      'The teams the app always has, by id, with the name. Members are not '
      'here, and no team is ever deleted.',
  'videoProfiles': 'The video profiles, by id.$_complete',
  'monitors':
      'The monitors of usage, by id: `when` is a metric and what it is '
      'compared with, such as `network.outbound > 5GB`, of the whole project '
      'or of one database, bucket, function or site. `window` and `cooldown` '
      'are in seconds.$_complete',
};
