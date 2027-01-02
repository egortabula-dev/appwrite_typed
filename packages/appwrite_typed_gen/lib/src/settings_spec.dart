import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

/// A value of the `settings`, which may differ from server to server.
sealed class SettingValue {
  const SettingValue();
}

/// A value written in the spec.
final class WrittenValue extends SettingValue {
  /// Creates a [WrittenValue].
  const WrittenValue(this.value);

  /// Text, a number, `true` or `false`, a list of text, or JSON.
  final Object value;
}

/// A value read from a variable of the process: `{env: NAME}`.
final class VariableValue extends SettingValue {
  /// Creates a [VariableValue].
  const VariableValue(this.name);

  /// The name of the variable, without the one of the environment.
  final String name;
}

/// A value for each environment that has one: `{dev: ..., prod: ...}`.
final class EnvironmentValue extends SettingValue {
  /// Creates an [EnvironmentValue].
  const EnvironmentValue(this.values);

  /// The values by the name of the environment.
  final Map<String, SettingValue> values;
}

/// One thing the settings describe: a policy, a platform, a webhook.
final class DeclaredSetting {
  /// Creates a [DeclaredSetting].
  const DeclaredSetting({
    required this.section,
    required this.id,
    required this.values,
    this.kind,
    this.environment,
    this.span,
  });

  /// The section it is in.
  final SettingsSection section;

  /// What tells it from the others of [section].
  final String id;

  /// Which of the kinds of [section] it is, where there are several.
  final String? kind;

  /// What is written of it, by the name of the field.
  final Map<String, SettingValue> values;

  /// The one environment it is for, or null for all of them.
  final String? environment;

  /// Where it is in the spec.
  final SourceSpan? span;

  /// How a message names it, such as `webhooks.orders`.
  String get place => section.placeOf(id);

  /// The fields it may have.
  Map<String, SettingField> get fields => section.fieldsOf(id, kind);
}

/// The `settings` of the spec: how the project is to be set up.
///
/// `awgen apply` makes a server so. What is not written is not touched.
final class DeclaredSettings {
  /// Creates [DeclaredSettings].
  const DeclaredSettings({
    required this.items,
    required this.sections,
    this.path,
  });

  /// Reads the settings [yaml].
  ///
  /// [environments] are the names of the environments of the spec, which a
  /// value may be written for one by one. [readText] returns the text of the
  /// file at a path relative to the spec. [path] is the file the settings
  /// are in, when it is not the spec itself.
  factory DeclaredSettings.read(
    SpecMap yaml, {
    Set<String> environments = const {},
    String Function(SpecText path)? readText,
    String? path,
  }) => _Reader(environments, readText).read(yaml, path);

  /// Everything that is described, in the order of the file.
  final List<DeclaredSetting> items;

  /// The sections that are written, each with the environments it is written
  /// for. Null is for all of them.
  final Map<SettingsSection, Set<String>?> sections;

  /// The path of the file the settings are in, as the spec writes it. Null
  /// when they are in the spec itself.
  final String? path;

  /// The variables the values are read from, without the names of the
  /// environments.
  Set<String> get variables {
    Iterable<String> of(SettingValue value) => switch (value) {
      WrittenValue() => const [],
      VariableValue(:final name) => [name],
      EnvironmentValue(:final values) => values.values.expand(of),
    };
    return {for (final item in items) ...item.values.values.expand(of)};
  }

  /// Whether [section] is written for [environment].
  bool has(SettingsSection section, String? environment) =>
      sections.containsKey(section) &&
      (sections[section]?.contains(environment) ?? true);
}

final class _Reader {
  _Reader(this.environments, this.readText);

  final Set<String> environments;
  final String Function(SpecText path)? readText;

  final _items = <DeclaredSetting>[];
  final _sections = <SettingsSection, Set<String>?>{};

  DeclaredSettings read(SpecMap yaml, String? path) {
    _group(yaml, '');
    return DeclaredSettings(items: _items, sections: _sections, path: path);
  }

  /// Reads the sections under [prefix]: `auth.` for those of `auth`.
  void _group(SpecMap yaml, String prefix) {
    final problems = yaml.problems;
    final below = <String>{
      for (final name in [
        for (final section in settingsSections) section.name,
        ...cloudSections,
        ...plannedSections.keys,
      ])
        if (name.startsWith(prefix))
          name.substring(prefix.length).split('.').first,
    };
    yaml.keys(
      // For the editor, in a file of its own.
      {if (prefix.isEmpty) r'$schema', ...below},
      hints: const {
        'authMethods': 'It is `auth.methods`.',
        'oauth2': 'It is `auth.oauth2`.',
        'policies': 'It is `auth.policies`.',
        'services': 'It is `api.services`.',
        'protocols': 'It is `api.protocols`.',
        'smtp': 'It is `mail.smtp`.',
        'templates': 'It is `mail.templates`.',
        'providers': 'It is `messaging.providers`.',
        'topics': 'It is `messaging.topics`.',
        'apiKeys': 'It is `keys`.',
      },
    );
    for (final key in below) {
      if (!yaml.contains(key)) continue;
      final name = '$prefix$key';
      problems.guard(() {
        if (cloudSections.contains(name)) {
          throw GenerationException(
            'Settings: `$name` is there only on Appwrite Cloud, and awgen '
            'does not set it yet.',
            span: yaml[key]?.span ?? yaml.span,
          );
        }
        if (plannedSections[name] case final reason?) {
          throw GenerationException(
            'Settings: awgen does not set `$name` yet: $reason',
            span: yaml[key]?.span ?? yaml.span,
          );
        }
        final section = sectionNamed(name);
        if (section == null) {
          if (yaml[key] case final node?) {
            _group(node.map('Settings, `$name`'), '$name.');
          }
          return;
        }
        _section(section, yaml, key);
      });
    }
  }

  void _section(SettingsSection section, SpecMap yaml, String key) {
    final node = yaml[key];
    final what = 'Settings, `${section.name}`';
    // A key with nothing under it is not an empty list: that is `{}`.
    if (node == null) return;
    _sections[section] = null;
    if (section.isSingle) {
      // One thing and not a list of them: its fields are right here.
      if (section.bareField case final field?) {
        _add(section, SpecText('', node.span), {
          field: _value(node, section.fieldsOf('', null)[field]!, what),
        });
      } else {
        _item(section, SpecText('', node.span), node);
      }
      return;
    }
    if (section.isListed && node is! SpecMap) {
      _listed(section, node, null);
      return;
    }
    final entries = node.map(what).entries();
    // No name of these can be the one of an environment.
    if (section.isSplit &&
        entries.isNotEmpty &&
        entries.every((entry) => environments.contains(entry.$1.value))) {
      _sections[section] = {for (final (name, _) in entries) name.value};
      for (final (name, part) in entries) {
        node.problems.guard(() {
          if (section.isListed) {
            _listed(section, part, name.value);
          } else {
            _entries(
              section,
              part.mapOrEmpty(what).entries(),
              environment: name.value,
            );
          }
        });
      }
      return;
    }
    if (section.isListed) {
      if (entries.any((entry) => entry.$1.value == 'id')) {
        _listed(section, node, null);
        return;
      }
      node.fail(
        '$what: write a list'
        '${environments.isEmpty ? '' : ', or one for each environment'}.',
      );
    }
    _entries(section, entries);
  }

  void _entries(
    SettingsSection section,
    List<(SpecText, SpecNode)> entries, {
    String? environment,
  }) {
    for (final (id, node) in entries) {
      node.problems.guard(() {
        if (section.isNested) {
          for (final (inner, item)
              in node
                  .map('Settings, `${section.placeOf(id.value)}`')
                  .entries()) {
            node.problems.guard(
              () => _item(
                section,
                SpecText('${id.value}/${inner.value}', id.span),
                item,
                environment: environment,
              ),
            );
          }
          return;
        }
        _item(section, id, node, environment: environment);
      });
    }
  }

  /// Reads a list of things that are told apart by their `id`.
  void _listed(SettingsSection section, SpecNode node, String? environment) {
    final items = node is SpecList ? node.items : [node];
    for (final item in items) {
      node.problems.guard(() {
        if (item is! SpecMap) {
          _add(section, item.located(), const {}, environment: environment);
          return;
        }
        final map = item.map('Settings, `${section.name}`');
        _known(map, {'id', ...section.fieldsOf('', null).keys});
        final id = map
            .need('id', '${map.subject}: it needs an `id`.')
            .located();
        _add(
          section,
          id,
          _values(section, id.value, null, map), //
          environment: environment,
        );
      });
    }
  }

  void _item(
    SettingsSection section,
    SpecText id,
    SpecNode node, {
    String? environment,
  }) {
    section.checkId(id);
    final place = section.placeOf(id.value);
    final label = 'Settings, `$place`';
    final short = section.shortField(id.value);
    if (short != null && _isShort(node)) {
      final field = section.fieldsOf(id.value, null)[short]!;
      _add(
        section,
        id,
        {short: _value(node, field, label)},
        environment: environment,
      );
      return;
    }
    final map = node.map(label);
    final kinds = section.kinds;
    String? kind;
    if (kinds != null) {
      _known(map, {'type', for (final fields in kinds.values) ...fields.keys});
      final type = map
          .need(
            'type',
            '$label: `type` says which it is: ${kinds.keys.join(', ')}.',
          )
          .located();
      if (!kinds.containsKey(type.value)) {
        throw GenerationException(
          '$label: there is no type `$type`. Known: ${kinds.keys.join(', ')}.',
          span: type.span,
          hint: didYouMean(type.value, kinds.keys),
        );
      }
      kind = type.value;
    }
    _add(
      section,
      id,
      _values(section, id.value, kind, map),
      kind: kind,
      environment: environment,
    );
  }

  /// Whether [node] is a value and not a mapping of fields.
  bool _isShort(SpecNode node) => switch (node) {
    SpecMap() =>
      !node.isEmpty &&
          (node.contains('env') ||
              node.entries().every(
                (entry) => environments.contains(entry.$1.value),
              )),
    SpecScalar(value: null) => false,
    _ => true,
  };

  void _known(SpecMap map, Set<String> fields) => map.keys(fields);

  Map<String, SettingValue> _values(
    SettingsSection section,
    String id,
    String? kind,
    SpecMap map,
  ) {
    final fields = section.fieldsOf(id, kind);
    map.keys({
      if (kind != null) 'type',
      if (section.isListed) 'id',
      ...fields.keys,
    });
    return {
      for (final MapEntry(key: name, value: field) in fields.entries)
        if (map[name] case final node?)
          name: ?map.problems.guard(
            () => _value(node, field, 'Settings, `${section.placeOf(id)}`'),
          ),
    };
  }

  SettingValue _value(SpecNode node, SettingField field, String at) {
    if (node is SpecMap && !node.isEmpty) {
      final entries = node.entries();
      if (entries.length == 1 &&
          entries.single.$1.value == 'env' &&
          // What a person keeps there is not ours to read.
          (field.type != SettingType.json || field.isSecret)) {
        final name = entries.single.$2.located();
        if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name.value)) {
          throw GenerationException(
            '$at: `$name` cannot be the name of a variable.',
            span: name.span,
          );
        }
        return VariableValue(name.value);
      }
      if (field.type == SettingType.text &&
          !field.isSecret &&
          entries.length == 1 &&
          entries.single.$1.value == 'file') {
        final path = entries.single.$2.located();
        final read = readText;
        if (read == null) {
          node.fail('$at: there is no directory to read `$path` from.');
        }
        return WrittenValue(read(path));
      }
      if (field.type != SettingType.json &&
          entries.every((entry) => environments.contains(entry.$1.value))) {
        return EnvironmentValue({
          for (final (name, value) in entries)
            name.value: _value(value, field, at),
        });
      }
    }
    if (field.isSecret) {
      node.fail(
        '$at: `${field.name}` is a secret, and the spec is no place for one. '
        'Write `{env: NAME}` and set the variable NAME.',
      );
    }
    final value = switch (field.type) {
      SettingType.text => node.name(),
      SettingType.boolean => node.boolean(),
      SettingType.integer => node.integer(),
      SettingType.texts => [
        for (final item in node.list().names()) item.value,
      ],
      SettingType.json => node.json(),
    };
    if (field.allowed case final allowed?) {
      for (final one in value is List ? value : [value]) {
        if (allowed.contains('$one')) continue;
        node.fail(
          '$at: `${field.name}` cannot be `$one`. Known: '
          '${allowed.join(', ')}.',
          hint: didYouMean('$one', allowed),
        );
      }
    }
    return WrittenValue(value);
  }

  void _add(
    SettingsSection section,
    SpecText id,
    Map<String, SettingValue> values, {
    String? kind,
    String? environment,
  }) {
    final item = DeclaredSetting(
      section: section,
      id: id.value,
      kind: kind,
      values: values,
      environment: environment,
      span: id.span,
    );
    if (_items.any(
      (other) =>
          other.section == section &&
          other.id == item.id &&
          other.environment == environment,
    )) {
      throw GenerationException(
        'Settings: `${item.place}` is there twice.',
        span: id.span,
      );
    }
    if (section.forbids(item) case final reason?) {
      throw GenerationException('Settings: $reason', span: id.span);
    }
    _items.add(item);
  }
}
