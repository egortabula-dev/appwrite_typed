/// Naming helpers shared by the emitters.
library;

List<String> _split(String value) => value
    .replaceAllMapped(
      RegExp('([a-z0-9])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    )
    .split(RegExp('[^A-Za-z0-9]+'))
    .where((word) => word.isNotEmpty)
    .toList();

/// `order_items` → `OrderItems`.
String pascal(String value) => _split(
  value,
).map((word) => word[0].toUpperCase() + word.substring(1)).join();

/// `order_items` → `orderItems`.
String camel(String value) {
  final name = pascal(value);
  return name[0].toLowerCase() + name.substring(1);
}

/// `OrderItems` → `order_items`.
String snake(String value) =>
    _split(value).map((word) => word.toLowerCase()).join('_');

/// `OrderItems` → `order items`.
String words(String value) =>
    _split(value).map((word) => word.toLowerCase()).join(' ');

/// The indefinite article for [value].
///
/// Words like `user` and `unit` start with a vowel letter but a consonant
/// sound, so they take `a`.
String article(String value) =>
    RegExp('^(us[aeu]|uni|uti|eu|one)', caseSensitive: false).hasMatch(value)
    ? 'a'
    : 'AEIOUaeiou'.contains(value[0])
    ? 'an'
    : 'a';

/// A naive singular form: `orders` → `order`, `companies` → `company`.
String singular(String value) => value.endsWith('ies')
    ? '${value.substring(0, value.length - 3)}y'
    : value.endsWith('s')
    ? value.substring(0, value.length - 1)
    : value;

const _reserved = {
  'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
  'class', 'const', 'continue', 'default', 'do', 'else', 'enum', 'extends',
  'false', 'final', 'finally', 'for', 'if', 'in', 'is', 'new', 'null',
  'return', 'super', 'switch', 'this', 'throw', 'true', 'try', 'var', 'void',
  'while', 'with', 'values', 'index', 'name', //
};

/// A valid Dart identifier for an enum constant holding [element].
String enumConstant(String element) {
  final name = camel(element);
  if (name.isEmpty) return 'empty';
  if (RegExp('^[0-9]').hasMatch(name)) return 'value$name';
  return _reserved.contains(name) ? '${name}Value' : name;
}

/// Wraps [text] into `///` lines no longer than 80 columns at [indent].
String docComment(String text, {int indent = 0}) {
  final width = 80 - indent - 4;
  final lines = <String>[];
  for (final paragraph in text.split('\n')) {
    if (paragraph.trim().isEmpty) {
      lines.add('///');
      continue;
    }
    var line = '';
    for (final word in paragraph.trim().split(RegExp(r'\s+'))) {
      if (line.isNotEmpty && line.length + 1 + word.length > width) {
        lines.add('/// $line');
        line = word;
      } else {
        line = line.isEmpty ? word : '$line $word';
      }
    }
    lines.add('/// $line');
  }
  return lines.join('\n');
}

/// A Dart string literal for [value].
String literal(String value) => value.contains(r'$')
    ? "r'${value.replaceAll("'", r"\'")}'"
    : "'${value.replaceAll(r'\', r'\\').replaceAll("'", r"\'")}'";

/// Sorted import directives for [uris].
String imports(Iterable<String> uris) {
  final sorted = uris.toSet().toList()
    ..sort((a, b) {
      final aDart = a.startsWith('dart:');
      final bDart = b.startsWith('dart:');
      if (aDart != bDart) return aDart ? -1 : 1;
      return a.compareTo(b);
    });
  return sorted.map((uri) => "import '$uri';").join('\n');
}
