import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:source_span/source_span.dart';
import 'package:yaml/yaml.dart';

/// Text of the spec that a later stage checks against the schema, with the
/// place it was written at.
final class SpecText {
  /// Creates a [SpecText].
  const SpecText(this.value, [this.span]);

  /// The text.
  final String value;

  /// Where it is in the spec file.
  final SourceSpan? span;

  @override
  String toString() => value;
}

/// Reads the spec [source] into a tree that can only be read by saying what
/// is expected at each place.
///
/// The source is JSON when [sourceUrl] says so, and YAML otherwise. [what] is
/// how messages name the file.
///
/// [problems] receives what is wrong but does not stop the reading, such as
/// a key nothing reads.
SpecMap readSpec(
  String source, {
  required Problems problems,
  Uri? sourceUrl,
  String what = 'The spec',
}) {
  final isJson = sourceUrl != null && isJsonFile(sourceUrl.path);
  if (isJson) _expectJson(source, sourceUrl, what);
  final YamlNode root;
  try {
    root = loadYamlNode(
      isJson ? jsonForYaml(source) : source,
      sourceUrl: sourceUrl,
    );
  } on YamlException catch (error) {
    throw GenerationException(
      '$what is not valid ${isJson ? 'JSON' : 'YAML'}: ${error.message}',
      span: switch (error.span) {
        final SourceSpan span => _onOneLine(span),
        null => null,
      },
    );
  }
  final start = root.span.start.pointSpan();
  if (root is! YamlMap) {
    throw GenerationException(
      '$what must be a ${isJson ? 'JSON object' : 'YAML mapping'}.',
      span: start,
    );
  }
  return SpecMap._(root, what, '', start, problems, isItem: false);
}

/// Stops unless [source] is JSON. The YAML parser would take more, such as a
/// comment, and other tools would then not read the file.
void _expectJson(String source, Uri url, String what) {
  try {
    jsonDecode(source);
  } on FormatException catch (error) {
    throw GenerationException(
      '$what is not valid JSON: ${error.message}.',
      span: SourceFile.fromString(
        source,
        url: url,
      ).location((error.offset ?? 0).clamp(0, source.length)).pointSpan(),
    );
  }
}

/// One node of the spec: a mapping, a list or a single value.
///
/// The YAML value under it cannot be taken out as it is. A reader says what
/// it expects, [map], [list], [text], [name] or [boolean], and anything else
/// in the file is a problem that names the place.
sealed class SpecNode {
  SpecNode._(
    this._owner,
    this._path,
    this._pointer,
    this.problems, {
    required this._isItem,
  });

  factory SpecNode._of(
    YamlNode node,
    String owner,
    String path,
    SourceSpan pointer,
    Problems problems, {
    required bool isItem,
  }) => switch (node) {
    YamlMap() => SpecMap._(
      node,
      owner,
      path,
      pointer,
      problems,
      isItem: isItem,
    ),
    YamlList() => SpecList._(
      node,
      owner,
      path,
      pointer,
      problems,
      isItem: isItem,
    ),
    YamlScalar() => SpecScalar._(
      node,
      owner,
      path,
      pointer,
      problems,
      isItem: isItem,
    ),
    // Nothing else comes out of the YAML parser.
    _ => throw StateError('A YAML node of the kind ${node.runtimeType}.'),
  };

  /// The words that name the part of the spec this node belongs to, such as
  /// ``Table `orders` ``.
  final String _owner;

  /// The keys that lead from that part to this node, such as `package.name`.
  final String _path;

  /// The key or the list item that holds this node.
  final SourceSpan _pointer;

  final bool _isItem;

  /// Receives the problems that do not stop the reading.
  final Problems problems;

  YamlNode get _node;

  /// What the node holds, as a message calls it.
  String get _kind;

  /// The words that name this node in a message.
  String get subject => switch ((_path, _isItem)) {
    ('', _) => _owner,
    (_, true) => '$_owner: an item of `$_path`',
    _ => '$_owner: `$_path`',
  };

  /// Where a message about this node points.
  ///
  /// The node itself when it sits on one line, otherwise the key or the item
  /// that holds it: a block of several lines says less than its first one.
  SourceSpan get span {
    final own = _node.span;
    return own.length == 0 || own.start.line != own.end.line ? _pointer : own;
  }

  /// A problem at this node.
  GenerationException error(String message, {String? hint}) =>
      GenerationException(message, span: span, hint: hint);

  /// Stops reading the part of the spec this node is in.
  Never fail(String message, {String? hint}) =>
      throw error(message, hint: hint);

  /// Records a problem and lets the reading go on.
  void report(String message, {String? hint}) =>
      problems.add(Problem(message, span: span, hint: hint));

  Never _mismatch(String expected, {String? subject, String? hint}) => fail(
    '${subject ?? this.subject} must be $expected, but is $_kind.',
    hint: hint,
  );

  /// This node as a mapping. With a [label], the mapping and everything
  /// under it is named by it in messages.
  SpecMap map([String? label]) => switch (this) {
    final SpecMap map => label == null ? map : map._labelled(label),
    _ => _mismatch('a mapping', subject: label),
  };

  /// This node as a mapping, where nothing written counts as an empty one.
  SpecMap mapOrEmpty([String? label]) => switch (this) {
    SpecScalar(value: null) => SpecMap._(
      YamlMap(),
      label ?? _owner,
      label == null ? _path : '',
      _pointer,
      problems,
      isItem: label == null && _isItem,
    ),
    _ => map(label),
  };

  /// This node as a list.
  SpecList list() => switch (this) {
    final SpecList list => list,
    _ => _mismatch('a list'),
  };

  /// This node as text.
  String text() => switch (this) {
    SpecScalar(:final String value) => value,
    SpecScalar(value: num() || bool()) => _mismatch(
      'text',
      hint: 'Write it in quotes.',
    ),
    _ => _mismatch('text'),
  };

  /// This node as a name or an id: text, or a number written without quotes
  /// in the very way it reads. A number YAML reads into something else than
  /// was written, such as `2.10` or `007`, has to be put in quotes: what was
  /// meant cannot be told from it.
  String name() => switch (this) {
    SpecScalar(:final String value) => value,
    SpecScalar(value: final Object number) when '$number' == _node.span.text =>
      '$number',
    SpecScalar(value: num() || bool()) => _mismatch(
      'text',
      hint: 'Write it in quotes.',
    ),
    _ => _mismatch('text'),
  };

  /// This node as a [name] with its place.
  SpecText located() => SpecText(name(), span);

  /// This node as `true` or `false`.
  bool boolean() => switch (this) {
    SpecScalar(:final bool value) => value,
    _ => _mismatch('`true` or `false`'),
  };

  /// This node as a whole number.
  int integer() => switch (this) {
    SpecScalar(:final int value) => value,
    _ => _mismatch('a whole number'),
  };

  /// This node as JSON that is passed on without a look at what is in it.
  Object json() => switch (this) {
    SpecMap(:final entries) => {
      for (final (key, node) in entries()) key.value: node._jsonOrNull(),
    },
    SpecList(:final items) => [for (final node in items) node._jsonOrNull()],
    SpecScalar(:final Object value) => value,
    _ => _mismatch('JSON'),
  };

  Object? _jsonOrNull() => switch (this) {
    SpecScalar(value: null) => null,
    _ => json(),
  };
}

/// A mapping of the spec.
///
/// Either its keys are names the spec chooses, read with [entries], or they
/// are the keys the generator knows, declared with [keys] and read one by
/// one: a misspelled key is then reported, not left out without a word.
final class SpecMap extends SpecNode {
  SpecMap._(
    this._node,
    super._owner,
    super._path,
    super._pointer,
    super.problems, {
    required super.isItem,
  }) : super._();

  @override
  final YamlMap _node;

  Set<String>? _known;

  /// Told of every mapping whose [keys] are said, and of the keys. Only a
  /// test listens: it compares them with `spec.schema.json`.
  static void Function(YamlMap node, Set<String> known)? onKeys;

  @override
  String get _kind => 'a mapping';

  SpecMap _labelled(String label) =>
      SpecMap._(_node, label, '', _pointer, problems, isItem: false);

  /// Whether nothing is written in the mapping.
  bool get isEmpty => _node.isEmpty;

  /// Whether [key] is written, with a value or without one.
  bool contains(String key) => _node.containsKey(key);

  /// Says which keys the spec knows at this place, and reports every other
  /// key that is written. [note] is added to each report. [hints] says what
  /// to write in place of a key that people are likely to try.
  ///
  /// A mapping read by its keys is opened with this, before anything is read
  /// from it: what is known does not depend on what was read by the time a
  /// problem stopped the reading, and reading a key that is not listed here
  /// is a mistake of the generator, which its tests then catch.
  void keys(
    Set<String> known, {
    String note = '',
    Map<String, String> hints = const {},
  }) {
    _known = known;
    onKeys?.call(_node, known);
    final sorted = known.toList()..sort();
    for (final key in _node.nodes.keys.cast<YamlNode>()) {
      final name = '${key.value}';
      if (key.value is String && known.contains(name)) continue;
      problems.add(
        Problem(
          '$subject: unknown key `${_short(name)}`. Known keys: '
          '${sorted.join(', ')}.$note',
          span: _onOneLine(key.span),
          hint: hints[name] ?? didYouMean(name, sorted),
        ),
      );
    }
  }

  /// What is written under [key], or null when the key is absent or has no
  /// value.
  SpecNode? operator [](String key) {
    if (!(_known?.contains(key) ?? false)) {
      throw StateError(
        'The generator reads `$key` of $subject, which is not among the '
        'keys it says it knows there.',
      );
    }
    final value = _node.nodes[key];
    if (value == null || (value is YamlScalar && value.value == null)) {
      return null;
    }
    return SpecNode._of(
      value,
      _owner,
      _path.isEmpty ? key : '$_path.$key',
      _keySpan(key),
      problems,
      isItem: false,
    );
  }

  /// What is written under [key], which the spec cannot go without:
  /// [message] says so, at the key when it is there with nothing under it.
  SpecNode need(String key, String message) =>
      this[key] ??
      (throw GenerationException(
        message,
        span: contains(key) ? _keySpan(key) : span,
      ));

  /// Every key with what is under it, for a mapping whose keys are names the
  /// spec chooses: table ids, query names and the like.
  List<(SpecText, SpecNode)> entries() => [
    for (final MapEntry(:YamlNode key, :value) in _node.nodes.entries)
      (
        switch (key) {
          YamlScalar(value: final String name) => SpecText(name, key.span),
          YamlScalar(value: final Object number)
              when '$number' == key.span.text =>
            SpecText('$number', key.span),
          _ => throw GenerationException(
            '$subject: a key must be text.',
            span: key.span.start.pointSpan(),
            hint: key is YamlScalar && key.value != null
                ? 'Write it in quotes.'
                : null,
          ),
        },
        SpecNode._of(
          value,
          _owner,
          switch (key.value) {
            final Object name when _path.isEmpty => '$name',
            final name => '$_path.$name',
          },
          key.span,
          problems,
          isItem: false,
        ),
      ),
  ];

  SourceSpan _keySpan(String key) => _node.nodes.keys
      .cast<YamlNode>()
      .firstWhere((node) => node.value == key)
      .span;
}

/// A list of the spec.
final class SpecList extends SpecNode {
  SpecList._(
    this._node,
    super._owner,
    super._path,
    super._pointer,
    super.problems, {
    required super.isItem,
  }) : super._();

  @override
  final YamlList _node;

  @override
  String get _kind => 'a list';

  /// Whether the list has no items.
  bool get isEmpty => _node.isEmpty;

  /// The items of the list.
  List<SpecNode> get items => [
    for (final item in _node.nodes)
      SpecNode._of(
        item,
        _owner,
        _path,
        item.span.start.pointSpan(),
        problems,
        isItem: true,
      ),
  ];

  /// The items of a list of names.
  List<SpecText> names() => [for (final item in items) item.located()];
}

/// A single value of the spec.
final class SpecScalar extends SpecNode {
  SpecScalar._(
    this._node,
    super._owner,
    super._path,
    super._pointer,
    super.problems, {
    required super.isItem,
  }) : super._();

  @override
  final YamlScalar _node;

  /// The value as YAML read it: text, a number, `true`, `false` or nothing.
  Object? get value => _node.value;

  @override
  String get _kind => switch (value) {
    null => 'empty',
    String() => 'text',
    num() => 'a number',
    bool() => '`true` or `false`',
    _ => 'something else',
  };
}

/// [span] when it is on one line, otherwise the point it starts at: several
/// lines say less than the first one.
SourceSpan _onOneLine(SourceSpan span) =>
    span.start.line == span.end.line ? span : span.start.pointSpan();

/// [text] cut to a length that fits a message.
String _short(String text) =>
    text.length <= 60 ? text : '${text.substring(0, 57)}...';
