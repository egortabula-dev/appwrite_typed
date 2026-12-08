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

const _irregular = {
  'people': 'person',
  'children': 'child',
  'men': 'man',
  'women': 'woman',
  'movies': 'movie',
  'cookies': 'cookie',
  'statuses': 'status',
  'bonuses': 'bonus',
  'buses': 'bus',
};

/// A simple singular form: `orders` → `order`, `companies` → `company`,
/// `addresses` → `address`, `people` → `person`.
///
/// Only the last word of [value] changes. A word with no singular of its
/// own, such as `news` or `series`, stays as it is: the spec then has to
/// name the model and the plural itself.
String singular(String value) {
  final at = value.lastIndexOf(RegExp('[^A-Za-z0-9]|(?<=[a-z0-9])(?=[A-Z])'));
  final head = value.substring(0, at + 1);
  final word = value.substring(at + 1);
  final lower = word.toLowerCase();
  String cut(int length) => word.substring(0, word.length - length);
  final result = switch (lower) {
    _ when _irregular.containsKey(lower) =>
      word[0] + _irregular[lower]!.substring(1),
    'news' || 'series' || 'species' => word,
    _ when RegExp(r'(ss|us|is)$').hasMatch(lower) => word,
    _ when lower.endsWith('ies') => '${cut(3)}y',
    _ when RegExp(r'(ss|sh|ch|x|z)es$').hasMatch(lower) => cut(2),
    _ when lower.endsWith('s') => cut(1),
    _ => word,
  };
  return '$head$result';
}

/// The words of Dart nothing can be named with.
const dartKeywords = {
  'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
  'class', 'const', 'continue', 'default', 'do', 'else', 'enum', 'extends',
  'false', 'final', 'finally', 'for', 'if', 'in', 'is', 'new', 'null',
  'return', 'super', 'switch', 'this', 'throw', 'true', 'try', 'var', 'void',
  'while', 'with', 'rethrow', //
};

/// What every object has.
const objectMembers = {'hashCode', 'runtimeType', 'toString', 'noSuchMethod'};

const Set<String> _reserved = {
  ...dartKeywords,
  ...objectMembers,
  // What every enum has, and what a generated one adds.
  'values', 'index', 'name', 'value', //
};

/// A valid Dart identifier for an enum constant holding [element].
///
/// [members] names what the enum declares besides its constants and what
/// every generated enum has, such as a field `id`: a constant cannot take
/// the name of one.
///
/// Two values can come to one identifier: use [enumConstants] for the
/// constants of one enum.
String enumConstant(String element, {Set<String> members = const {}}) {
  // A value with no letter and no digit of the identifiers of Dart, such as
  // an empty one or one in another script, has nothing to make a name of.
  if (_split(element).isEmpty) return 'empty';
  final name = camel(element);
  if (RegExp('^[0-9]').hasMatch(name)) return 'value$name';
  return _reserved.contains(name) || members.contains(name)
      ? '${name}Value'
      : name;
}

/// The constants of a generated enum of [values]: each value to its own
/// identifier. [members] is what [enumConstant] takes.
///
/// Values that would come to one identifier, such as `in-progress` and
/// `in_progress`, are told apart by a number, in the order of [values]: the
/// first keeps the name, the next ones are `inProgress2`, `inProgress3`.
Map<String, String> enumConstants(
  Iterable<String> values, {
  Set<String> members = const {},
}) {
  final taken = <String>{};
  String free(String base) {
    var name = base;
    for (var number = 2; !taken.add(name); number++) {
      name = '$base$number';
    }
    return name;
  }

  return {
    for (final value in values.toSet())
      value: free(enumConstant(value, members: members)),
  };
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
String literal(String value) {
  final hasControl = value.codeUnits.any((unit) => unit < 0x20 || unit == 0x7f);
  if (value.contains(r'$') && !value.contains("'") && !hasControl) {
    return "r'$value'";
  }
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAllMapped(
        RegExp('[\x00-\x1f\x7f]'),
        (match) => switch (match[0]) {
          '\n' => r'\n',
          '\r' => r'\r',
          '\t' => r'\t',
          final control => '\\u{${control!.codeUnitAt(0).toRadixString(16)}}',
        },
      );
  return "'$escaped'";
}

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
