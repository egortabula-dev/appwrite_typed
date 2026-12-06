import 'package:appwrite_typed_gen/src/emit/models.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _fpdart = 'package:fpdart/fpdart.dart';
const _mappable = 'package:dart_mappable/dart_mappable.dart';

/// The preferences of an account or of a team translated to Dart: a class
/// that holds them and an enum for each preference with a set of values.
class PrefsIR {
  /// Translates [prefs]. [prefix] starts the names of the classes, [holder]
  /// is what the preferences belong to, in the words of the server
  /// (`account`, `team`), and [change] the method of the client that changes
  /// them.
  const PrefsIR({
    required this.prefs,
    required this.prefix,
    required this.holder,
    required this.change,
  });

  /// The preferences of the spec.
  final List<PrefSpec> prefs;

  /// `Auth` or `Team`.
  final String prefix;

  /// `account` or `team`.
  final String holder;

  /// The method of the client that changes the preferences.
  final String change;

  /// Whether there are any.
  bool get isNotEmpty => prefs.isNotEmpty;

  /// The name of the class: `AuthPrefs`.
  String get className => '${prefix}Prefs';

  /// The type of the preferences: the generated class, or `Unit` when there
  /// are none.
  String get type => isNotEmpty ? className : 'Unit';

  String get _a =>
      '${RegExp('^[aeiou]').hasMatch(holder) ? 'an' : 'a'} $holder';

  /// The name of the enum of the values of [pref].
  String enumOf(PrefSpec pref) => '$prefix${pascal(pref.name)}';

  String _typeOf(PrefSpec pref) => switch (pref.type) {
    'string' => 'String',
    'int' => 'int',
    'double' => 'double',
    'bool' => 'bool',
    // Read and written as one: the preferences go back to the server whole,
    // so a value this build does not know has to survive the way.
    _ => 'EnumValue<${enumOf(pref)}>',
  };

  String _defaultOf(PrefSpec pref) => switch (pref.defaultValue) {
    final String value when pref.type == 'enum' =>
      'const KnownValue(${enumOf(pref)}.'
          '${enumConstants(pref.values)[value] ?? enumConstant(value)})',
    final String value => literal(value),
    final num value when pref.type == 'double' => '${value.toDouble()}',
    final Object value => '$value',
    null => 'const Option.none()',
  };

  /// The generated files, path to source.
  Map<String, String> emit(String package) => {
    for (final pref in prefs)
      if (pref.type == 'enum')
        'lib/src/models/${snake(enumOf(pref))}.dart': _emitEnum(pref),
    if (isNotEmpty)
      'lib/src/models/${snake(className)}.dart': _emitPrefs(
        package,
      ),
  };

  String _emitEnum(PrefSpec pref) => emitServerEnum(
    name: enumOf(pref),
    doc: 'The values of the `${pref.name}` preference of $_a.',
    values: pref.values,
  );

  String _emitPrefs(String package) {
    final hasOption = prefs.any((pref) => pref.defaultValue == null);
    final enums = [
      for (final pref in prefs)
        if (pref.type == 'enum') enumOf(pref),
    ];
    final unknowns = [
      for (final pref in prefs)
        if (pref.type == 'enum')
          unknownElement(
            pref.name,
            optional: pref.defaultValue == null,
            one: unknownEnum(
              '$holder.prefs.${pref.name}',
              origin: 'preference',
            ),
          ),
    ];
    final uris = {
      _mappable,
      if (hasOption || enums.isNotEmpty) _core,
      if (hasOption) _fpdart,
      for (final name in enums)
        'package:$package/src/models/${snake(name)}.dart',
    };
    String fieldType(PrefSpec pref) =>
        pref.defaultValue == null ? 'Option<${_typeOf(pref)}>' : _typeOf(pref);
    final changed =
        'To change some of them, give `$change` of the client a function '
        'that copies the current ones with `copyWith`.';
    final enumValues =
        'A preference with a set of values is an `EnumValue`: the $holder '
        'may hold a value this build does not know, set by a newer one. Such '
        'a value goes back to the server as it was read. To set a value, '
        'wrap the constant in a `KnownValue`.';
    final intro = [
      'The preferences of $_a.',
      changed,
      if (enums.isNotEmpty) enumValues,
    ].join('\n\n');
    final file = snake(className);
    return '''
${imports(uris)}

part '$file.mapper.dart';

${docComment(intro)}
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: enums)})
class $className with ${className}Mappable${reportsClause(unknowns)} {
  /// Creates ${article(className)} [$className].
  const $className({
    ${prefs.map((pref) => 'this.${pref.name} = ${_defaultOf(pref)},').join('\n')}
  });

  /// Deserialization factory from [Map].
  static const $className Function(Map<String, dynamic>) fromMap =
      ${className}Mapper.fromMap;

  ${prefs.map((pref) => '/// `${pref.name}`${pref.defaultValue == null ? ', when the $holder has set it' : '; `${pref.defaultValue}` until the $holder sets it'}.\nfinal ${fieldType(pref)} ${pref.name};').join('\n\n')}
${unknownValuesGetter(unknowns, 'these preferences')}}
''';
  }
}
