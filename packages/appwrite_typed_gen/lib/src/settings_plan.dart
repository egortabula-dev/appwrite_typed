import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/server_step.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';
import 'package:appwrite_typed_gen/src/settings_spec.dart';

/// One difference between a project and the `settings` of the spec.
final class SettingsStep extends ServerStep {
  /// Creates a [SettingsStep].
  const SettingsStep({
    required this.section,
    required this.place,
    required this.sign,
    required this.change,
    required this.drift,
    this.requests = const [],
    this.missing = const {},
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The section of the settings it is in.
  final SettingsSection section;

  @override
  final String place;
  @override
  final String sign;
  @override
  final String change;
  @override
  final String drift;

  /// What makes the change. May hold secrets: never printed.
  final List<SettingRequest> requests;

  /// The variables with a secret the change needs, which are not set.
  final Set<String> missing;
}

/// How a project and the settings of a spec differ.
typedef SettingsPlan = ({List<SettingsStep> steps, List<String> notes});

/// Compares [settings] with what the server of [api] has.
///
/// [environment] is the one of the spec the server is, [variables] those of
/// the process. With [sendSecrets] every secret of the settings is sent, as
/// the server does not tell whether it has another one.
///
/// With [isLookOnly] nothing is going to be changed, so a value that is read
/// from a variable which is not set is left out of the comparison and told in
/// the notes; otherwise it is an error.
Future<SettingsPlan> planSettings(
  DeclaredSettings settings,
  AppwriteApi api, {
  required String? environment,
  required Map<String, String> variables,
  bool sendSecrets = false,
  bool isLookOnly = false,
}) async {
  final reader = SettingsReader(api);
  final problems = Problems();
  final resolver = _Resolver(environment, variables);
  final resolved = {
    for (final item in settings.items)
      if ((item.environment == null || item.environment == environment) &&
          !_isForOthers(item, environment))
        item: ?problems.guard(() => resolver.resolve(item)),
  };
  // Before the first request: no server can give what is missing here.
  problems.throwIfAny();
  final steps = <SettingsStep>[];
  final notes = <String>[];
  for (final section in settingsSections) {
    if (!settings.has(section, environment)) continue;
    final server = <String, ServerSetting>{};
    for (final item in await section.read(reader)) {
      server.putIfAbsent(item.id, () => item);
    }
    for (final MapEntry(key: item, :value) in resolved.entries) {
      if (item.section != section) continue;
      final step = problems.guard(
        () => _stepOf(
          item,
          value,
          server[item.id],
          sendSecrets: sendSecrets,
          onUnset: isLookOnly
              ? (names) => notes.add(
                  'Not compared: `${item.place}` is read from '
                  '${names.map((name) => '`$name`').join(', ')}, which '
                  '${names.length == 1 ? 'is' : 'are'} not set.',
                )
              : null,
        ),
      );
      if (step != null) steps.add(step);
    }
    final declared = {
      for (final item in resolved.keys)
        if (item.section == section) item.id,
    };
    final others = [
      for (final item in server.values)
        if (!declared.contains(item.id)) item,
    ];
    if (section.isComplete) {
      for (final item in others) {
        steps.add(
          SettingsStep(
            section: section,
            place: section.placeOf(item.id),
            sign: '-',
            change: 'delete',
            drift: 'not in the spec',
            hold: Hold.loses,
            breaksClient: section.breaksOnDelete,
            requests: [section.delete(item)],
          ),
        );
      }
    } else if (section == sectionNamed('keys') && others.isNotEmpty) {
      final named = [
        for (final key in others) '${key.id} (${key.values['name']})',
      ];
      notes.add(
        'API keys of the server that are not in the spec: ${named.join(', ')}',
      );
    }
  }
  problems.throwIfAny();
  return (
    steps: [
      ...steps.where((step) => step.sign != '-'),
      ...steps.where((step) => step.sign == '-'),
    ],
    notes: notes,
  );
}

/// Makes [steps] on the server of [api] and returns what went wrong, one
/// text for each step that was not made. Tells [onDone] of each that was.
Future<List<String>> applySettings(
  List<SettingsStep> steps,
  AppwriteApi api, {
  required void Function(SettingsStep step) onDone,
}) async {
  final failures = <String>[];
  for (final step in steps) {
    try {
      for (final request in step.requests) {
        await request.send(api);
      }
      onDone(step);
    } on ServerRefusal catch (refusal) {
      if (refusal.isMissingScope) rethrow;
      failures.add('${step.place}: ${step.change}: ${refusal.message}');
    }
  }
  return failures;
}

/// Whether [item] is written for other environments than [environment]
/// alone: each of its values is one for each environment, and none of them is
/// for this one. Such an item is not a part of the settings here.
bool _isForOthers(DeclaredSetting item, String? environment) =>
    environment != null &&
    item.values.isNotEmpty &&
    item.values.values.every(
      (value) =>
          value is EnvironmentValue && !value.values.containsKey(environment),
    );

/// The step that makes [was] what [item] says, or null when it is so.
///
/// A value that is compared and read from a variable which is not set is
/// told to [onUnset] and left out; without [onUnset] it is an error.
SettingsStep? _stepOf(
  DeclaredSetting item,
  _Resolved resolved,
  ServerSetting? was, {
  required bool sendSecrets,
  void Function(Set<String> variables)? onUnset,
}) {
  final section = item.section;
  final fields = item.fields;
  final written = {...resolved.values.keys, ...resolved.missing.keys};
  Map<String, dynamic> everything({required bool isNew}) => {
    ...section.implied(
      item.id,
      written,
      isNew: isNew,
      fromVariables: {
        ...resolved.fromVariables.keys,
        ...resolved.missing.keys,
      },
    ),
    ...resolved.values,
  };
  final desired = everything(isNew: was == null);
  if (section.locksOut(item.id, desired)) {
    throw GenerationException(
      '`${item.place}` cannot be switched off: awgen could not reach the '
      'project any more.',
      span: item.span,
    );
  }

  String? variableOf(String name) =>
      resolved.fromVariables[name] ?? resolved.missing[name];

  String show(String name, Object? value) => switch (variableOf(name)) {
    // Whatever comes from a variable may be something to hide.
    final variable? => 'from `$variable`',
    null => _shown(value),
  };

  /// Everything about [item] that is told when it is made.
  String whole() => [
    ?item.kind,
    for (final name in {...desired.keys, ...resolved.missing.keys})
      if (fields[name]!.isQuiet) name else '$name ${show(name, desired[name])}',
  ].join(', ');

  void checkNeeded() {
    final lacking = [
      for (final field in fields.values)
        if (field.isNeeded &&
            !desired.containsKey(field.name) &&
            !resolved.missing.containsKey(field.name))
          '`${field.name}`',
    ];
    if (lacking.isEmpty) return;
    throw GenerationException(
      '`${item.place}` is not on the server, and to make it '
      '${lacking.join(', ')} ${lacking.length == 1 ? 'is' : 'are'} needed.',
      span: item.span,
    );
  }

  if (was == null) {
    checkNeeded();
    final requests = section.create(item.id, item.kind, desired);
    return SettingsStep(
      section: section,
      place: item.place,
      sign: '+',
      change: whole().isEmpty ? 'new' : whole(),
      drift: 'not on the server',
      hold: requests == null ? Hold.never : Hold.none,
      reason: requests == null ? section.refusal : null,
      requests: requests ?? const [],
      missing: resolved.missing.values.toSet(),
    );
  }

  SettingsStep anew(String change, String drift) {
    checkNeeded();
    return SettingsStep(
      section: section,
      place: item.place,
      sign: '~',
      change: change,
      drift: drift,
      hold: Hold.loses,
      reason: 'deleted and made anew',
      breaksClient: section.breaksOnDelete,
      requests: [
        section.delete(was),
        ...section.create(item.id, item.kind, everything(isNew: true))!,
      ],
      missing: resolved.missing.values.toSet(),
    );
  }

  if (section.kinds != null && was.kind != item.kind) {
    return anew(
      'type ${was.kind} → ${item.kind}',
      'type ${was.kind} on the server, ${item.kind} in the spec',
    );
  }
  final hidden = {
    for (final name in written)
      if (section.isHidden(fields[name]!, was)) name,
  };
  final missing = {
    for (final MapEntry(key: name, value: variable) in resolved.missing.entries)
      if (!hidden.contains(name)) variable,
  };
  if (missing.isNotEmpty) {
    if (onUnset == null) throw _unset(missing, item);
    onUnset(missing);
  }
  final changed = {
    for (final MapEntry(key: name, :value) in desired.entries)
      if (hidden.contains(name)
          ? sendSecrets
          : !section.isSame(fields[name]!, was.values[name], value))
        name,
    if (sendSecrets)
      for (final name in resolved.missing.keys) name,
  };
  if (changed.isEmpty) return null;
  final changes = [
    for (final name in changed)
      if (hidden.contains(name))
        '$name from `${variableOf(name)}`'
      else if (fields[name]!.isQuiet)
        name
      else
        '$name ${_shown(was.values[name])} → ${show(name, desired[name])}',
  ].join(', ');
  final drift = [
    for (final name in changed)
      if (hidden.contains(name))
        '$name cannot be compared'
      else if (fields[name]!.isQuiet)
        '$name differs'
      else
        [
          '$name ${_shown(was.values[name])} on the server',
          '${show(name, desired[name])} in the spec',
        ].join(', '),
  ].join('; ');
  final all = {
    for (final field in fields.values)
      if (!section.isHidden(field, was) && was.values[field.name] != null)
        field.name: was.values[field.name],
    ...desired,
  };
  final isOwnKey = was.kind == ownKeyKind;
  final requests = section.update(was, all, changed);
  if (requests == null) return anew(changes, drift);
  return SettingsStep(
    section: section,
    place: item.place,
    sign: '~',
    change: changes,
    drift: drift,
    hold: isOwnKey ? Hold.never : Hold.none,
    reason: isOwnKey
        ? 'awgen works with this very key: change it in the console'
        : null,
    breaksClient: changed.any(
      (name) =>
          !hidden.contains(name) &&
          section.breaks(item.id, name, was.values[name], desired[name]),
    ),
    requests: requests,
    missing: {
      for (final name in hidden) ?resolved.missing[name],
    },
  );
}

/// [value] as it is shown in a list of changes.
String _shown(Object? value) => switch (value) {
  null || '' => 'nothing',
  final List<dynamic> list => '[${list.join(', ')}]',
  final Map<String, dynamic> json => jsonEncode(json),
  _ => '$value',
};

GenerationException _unset(
  Set<String> names,
  DeclaredSetting item,
) => GenerationException(
  '`${item.place}` is read from ${names.map((name) => '`$name`').join(', ')}'
  ', which ${names.length == 1 ? 'is' : 'are'} not set.',
  span: item.span,
);

/// What a [DeclaredSetting] says of one server.
final class _Resolved {
  /// The values, by the name of the field.
  final values = <String, Object>{};

  /// The variables the values came from, by the name of the field.
  final fromVariables = <String, String>{};

  /// The variables that are not set, by the name of the field.
  final missing = <String, String>{};
}

final class _Resolver {
  _Resolver(this.environment, this.variables);

  final String? environment;
  final Map<String, String> variables;

  _Resolved resolve(DeclaredSetting item) {
    final resolved = _Resolved();
    void take(String name, SettingValue value) {
      switch (value) {
        case WrittenValue(:final value):
          resolved.values[name] = value;
        case EnvironmentValue(:final values):
          // An environment that is not named is not touched.
          if (values[environment] case final own?) take(name, own);
        case VariableValue(name: final variable):
          final found = _find(variable);
          if (found == null) {
            resolved.missing[name] = variable;
            return;
          }
          resolved.fromVariables[name] = found.$1;
          resolved.values[name] = _parse(item, item.fields[name]!, found);
      }
    }

    item.values.forEach(take);
    return resolved;
  }

  /// The variable [name] of the environment, or the one for all of them.
  (String, String)? _find(String name) {
    for (final candidate in [
      if (environment case final environment?)
        '${name}_${environment.toUpperCase()}',
      name,
    ]) {
      if (variables[candidate] case final value? when value.isNotEmpty) {
        return (candidate, value);
      }
    }
    return null;
  }

  Object _parse(
    DeclaredSetting item,
    SettingField field,
    (String, String) found,
  ) {
    final (name, text) = found;
    // The value itself is never told.
    Never wrong(String expected) => throw GenerationException(
      '`${item.place}`: the variable `$name` has to hold $expected.',
      span: item.span,
    );
    final value = switch (field.type) {
      SettingType.text => text,
      SettingType.integer =>
        int.tryParse(text.trim()) ?? wrong('a whole number'),
      SettingType.boolean =>
        bool.tryParse(text.trim()) ?? wrong('`true` or `false`'),
      SettingType.texts => [
        for (final part in text.split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ],
      SettingType.json => () {
        try {
          if (jsonDecode(text) case final Object json) return json;
          wrong('JSON');
        } on FormatException {
          wrong('JSON');
        }
      }(),
    };
    if (field.allowed case final allowed?) {
      for (final one in value is List ? value : [value]) {
        if (!allowed.contains('$one')) {
          wrong('one of: ${allowed.join(', ')}');
        }
      }
    }
    return value;
  }
}
