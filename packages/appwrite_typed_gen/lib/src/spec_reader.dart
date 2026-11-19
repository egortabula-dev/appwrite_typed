import 'package:appwrite_typed_gen/src/errors.dart';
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
/// [problems] receives what is wrong but does not stop the reading, such as
/// a key nothing reads.
SpecMap readSpec(
  String source, {
  required Problems problems,
  Uri? sourceUrl,
}) {
  final YamlNode root;
  try {
    root = loadYamlNode(source, sourceUrl: sourceUrl);
  } on YamlException catch (error) {
    throw GenerationException(
      'The spec is not valid YAML: ${error.message}',
      span: error.span,
    );
  }
  final start = root.span.start.pointSpan();
  if (root is! YamlMap) {
    throw GenerationException('The spec must be a YAML mapping.', span: start);
  }
  return SpecMap._(root, 'The spec', '', start, problems, isItem: false);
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

  /// The keys that lead from that part to this node, such as `core.git`.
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
      hint: 'Write it in quotes: "${_node.span.text}".',
    ),
    _ => _mismatch('text'),
  };

  /// This node as a name or an id: text, or a number written without quotes,
  /// which is then taken as it is written.
  String name() => switch (this) {
    SpecScalar(:final String value) => value,
    SpecScalar(value: num() || bool()) => _node.span.text,
    _ => _mismatch('text'),
  };

  /// This node as a [name] with its place.
  SpecText located() => SpecText(name(), span);

  /// This node as `true` or `false`.
  bool boolean() => switch (this) {
    SpecScalar(:final bool value) => value,
    _ => _mismatch('`true` or `false`'),
  };
}

/// A mapping of the spec.
///
/// It remembers which keys were asked for, so [close] can tell the keys
/// nothing reads: a misspelled key would otherwise be left out without a
/// word.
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

  final _asked = <String>{};

  @override
  String get _kind => 'a mapping';

  SpecMap _labelled(String label) =>
      SpecMap._(_node, label, '', _pointer, problems, isItem: false);

  /// Whether nothing is written in the mapping.
  bool get isEmpty => _node.isEmpty;

  /// Whether [key] is written, with a value or without one.
  bool contains(String key) => _node.containsKey(key);

  /// What is written under [key], or null when the key is absent or has no
  /// value.
  SpecNode? operator [](String key) {
    _asked.add(key);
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
  /// [message] says so.
  SpecNode need(String key, String message) => this[key] ?? fail(message);

  /// Every key with what is under it, for a mapping whose keys are names the
  /// spec chooses: table ids, query names and the like.
  List<(SpecText, SpecNode)> entries() => [
    for (final MapEntry(:YamlNode key, :value) in _node.nodes.entries)
      (
        switch (key) {
          YamlScalar(value: final String name) => SpecText(name, key.span),
          YamlScalar(value: num() || bool()) => SpecText(
            key.span.text,
            key.span,
          ),
          _ => throw GenerationException(
            '$subject: a key must be text.',
            span: key.span.start.pointSpan(),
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

  /// Reports the keys nothing asked for. [note] is added to each report.
  ///
  /// Called when the mapping has been read: the keys asked for by then are
  /// the keys the spec knows at this place.
  void close({String note = ''}) {
    final known = _asked.toList()..sort();
    for (final key in _node.nodes.keys.cast<YamlNode>()) {
      final name = '${key.value}';
      if (key.value is String && _asked.contains(name)) continue;
      problems.add(
        Problem(
          '$subject: unknown key `${_short(name)}`. Known keys: '
          '${known.join(', ')}.$note',
          span: key.span.start.line == key.span.end.line
              ? key.span
              : key.span.start.pointSpan(),
          hint: didYouMean(name, known),
        ),
      );
    }
  }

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

/// [text] cut to a length that fits a message.
String _short(String text) =>
    text.length <= 60 ? text : '${text.substring(0, 57)}...';
