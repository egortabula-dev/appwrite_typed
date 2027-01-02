import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

/// An enum of the application a column is read as in place of a generated
/// one: the `enums` key of a table.
class OwnEnumSpec {
  /// Creates an [OwnEnumSpec].
  const OwnEnumSpec({
    required this.type,
    required this.import,
    this.constants = const {},
    this.span,
  });

  /// Reads the enum the column [column] of the table [table] is read as.
  factory OwnEnumSpec.read(String table, SpecText column, SpecNode node) {
    final at = 'Table `$table`, `enums`, column `$column`';
    final settings = node.map(at)..keys(const {'type', 'import', 'constants'});
    final type = settings
        .need('type', '$at needs `type`, the name of the enum.')
        .text();
    if (!RegExp(r'^[A-Z][A-Za-z0-9_]*$').hasMatch(type)) {
      settings['type']!.fail(
        '$at: `$type` is not the name of an enum. Write it as the code '
        'declares it, such as `OrderStatus`.',
      );
    }
    final import = settings
        .need('import', '$at needs `import`, the library with `$type`.')
        .text();
    if (!RegExp(
      r'^package:[a-z_][a-z0-9_]*/[\w./-]+\.dart$',
    ).hasMatch(import)) {
      settings['import']!.fail(
        '$at: `import` is the library that declares `$type`, such as '
        '`package:orders_domain/orders_domain.dart`. The generated package '
        'and the application both depend on that package.',
      );
    }
    final constants = <String, SpecText>{};
    for (final (value, constant)
        in settings['constants']?.map('$at, `constants`').entries() ??
            const <(SpecText, SpecNode)>[]) {
      final name = constant.name();
      if (!RegExp(r'^[a-zA-Z$][\w$]*$').hasMatch(name) ||
          dartKeywords.contains(name)) {
        constant.fail(
          '$at: `$name` cannot be a constant of an enum. Write the constant '
          'of `$type` that stands for `$value` as the code declares it.',
        );
      }
      constants[value.value] = SpecText(name, constant.span);
    }
    return OwnEnumSpec(
      type: type,
      import: import,
      constants: constants,
      span: column.span,
    );
  }

  /// The name of the enum.
  final String type;

  /// The library that declares it.
  final String import;

  /// The constants named otherwise than awgen would name them, by the value
  /// on the server.
  final Map<String, SpecText> constants;

  /// Where the column is listed in the spec file.
  final SourceSpan? span;

  /// The package the enum is in.
  String get package =>
      import.substring('package:'.length, import.indexOf('/'));

  /// The class with the values of the constants on the server.
  String get holder => '${type}Values';

  /// The class `dart_mappable` names as the mapper of the enum.
  String get mapper => '${type}Mapper';
}
