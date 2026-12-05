import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:path/path.dart' as p;

/// A table or a bucket of a server: its id, and the name it has in the
/// console.
final class ServerItem {
  /// Creates a [ServerItem].
  const ServerItem({
    required this.id,
    required this.name,
    this.columns = const [],
  });

  /// Reads what the server sends. A column the server is still making or
  /// removing is left out, as it is from the snapshot.
  factory ServerItem.fromJson(Map<String, dynamic> json) => ServerItem(
    id: json[r'$id'] as String,
    name: json['name'] as String? ?? '',
    columns: [
      for (final column
          in (json['columns'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>())
        if (column['status'] == null || column['status'] == 'available')
          ColumnSchema(column),
    ],
  );

  /// The id.
  final String id;

  /// The name in the console.
  final String name;

  /// The columns of a table; empty for a bucket.
  final List<ColumnSchema> columns;
}

/// How the tables are laid out into packages.
enum PackageSplit {
  /// Every table and every bucket in one package.
  single('single'),

  /// A package for each table and each bucket.
  perTable('per-table');

  const PackageSplit(this.option);

  /// The name of the split on the command line.
  final String option;
}

/// Where the generated packages take the runtime package from.
typedef CoreSource = ({String? path, String? git});

/// The files of the checkout of appwrite_typed the generator runs from.
typedef Checkout = ({String core, String schema});

/// The checkout the generator runs from, or null when there is none that
/// stays where it is: a copy in the cache of pub is replaced by the next
/// version.
Future<Checkout?> findCheckout() async {
  final library = await Isolate.resolvePackageUri(
    Uri.parse('package:appwrite_typed_gen/appwrite_typed_gen.dart'),
  );
  if (library == null || !library.isScheme('file')) return null;
  final root = p.dirname(p.dirname(p.fromUri(library)));
  final cache = Platform.environment['PUB_CACHE'];
  final isCached =
      (cache != null && p.isWithin(cache, root)) ||
      RegExp(
        r'[/\\](\.pub-cache|Pub[/\\]Cache)[/\\]',
      ).hasMatch(root);
  final core = p.join(p.dirname(root), 'appwrite_typed');
  if (isCached || !File(p.join(core, 'pubspec.yaml')).existsSync()) {
    return null;
  }
  return (core: core, schema: p.join(root, 'spec.schema.json'));
}

/// What the first spec of a project is written from.
final class FirstSpec {
  /// Creates a [FirstSpec].
  const FirstSpec({
    required this.endpoint,
    required this.project,
    required this.database,
    required this.tables,
    required this.buckets,
    required this.chosen,
    required this.split,
    required this.packageName,
    required this.directory,
    required this.core,
    this.schemaPath,
  });

  /// The address of the API.
  final String endpoint;

  /// The id of the project.
  final String project;

  /// The id of the database.
  final String database;

  /// Every table of the database.
  final List<ServerItem> tables;

  /// The buckets to generate clients for.
  final List<ServerItem> buckets;

  /// The ids of the [tables] to generate clients for.
  final Set<String> chosen;

  /// How the tables are laid out.
  final PackageSplit split;

  /// The name of the one package of [PackageSplit.single].
  final String packageName;

  /// The directory the packages go to, relative to the spec; empty for the
  /// one of the spec.
  final String directory;

  /// Where the runtime package comes from, when it is known.
  final CoreSource core;

  /// The path of the JSON schema of the spec, when there is one to point
  /// an editor at.
  final String? schemaPath;

  /// The directory of the package [name], relative to the spec.
  String _directoryOf(String name) => p.posix.join(directory, name);

  /// The spec file.
  String toYaml() {
    final lines = [
      if (schemaPath case final path?) '# yaml-language-server: \$schema=$path',
      '# Written by `awgen init`. The columns and their types come from the',
      '# schema snapshot; here is what the schema does not say: which tables',
      '# get a client, what each can do and which queries it has.',
      '',
      'appwrite: "$appwriteServerVersion"',
      'endpoint: ${_scalar(endpoint)}',
      'project: ${_scalar(project)}',
      'database: ${_scalar(database)}',
      '',
      ..._core(),
      '',
      ...switch (split) {
        PackageSplit.single => _single(),
        PackageSplit.perTable => _perTable(),
      },
    ];
    return '${lines.join('\n')}\n';
  }

  List<String> _core() => [
    '# Where the generated packages take the `appwrite_typed` runtime from.',
    ...switch (core) {
      (:final path?, git: _) => [
        '# A path works only where the checkout is at the same place. For',
        '# other machines use `git: <address of the repository>` instead.',
        'core:',
        '  path: ${_scalar(path)}',
      ],
      (path: _, :final git?) => ['core:', '  git: ${_scalar(git)}'],
      _ => [
        '# Fill in one of the two: the packages do not resolve without it.',
        '# core:',
        '#   git: <address of the appwrite_typed repository>',
        '#   path: <a local checkout>/packages/appwrite_typed',
      ],
    },
  ];

  List<String> _single() {
    final names = _Names();
    return [
      'package:',
      '  name: $packageName',
      '  description: Client for the Appwrite project.',
      '  directory: ${_scalar(_directoryOf(packageName))}',
      ..._tables(chosen, names, indent: ''),
      ..._buckets(buckets, names, indent: ''),
    ];
  }

  List<String> _perTable() {
    final taken = <String>{};
    List<String> package(
      ServerItem item,
      String what,
      List<String> Function(_Names names) content,
    ) {
      final plural = _Names().of(item).plural;
      final base = '${snake(plural)}_client';
      var name = base;
      for (var number = 2; !taken.add(name); number++) {
        name = what == 'bucket' && number == 2
            ? '${snake(plural)}_files_client'
            : '${snake(plural)}${number}_client';
      }
      return [
        '  $name:',
        '    description: ${_scalar('Client for the ${item.id} $what.')}',
        '    directory: ${_scalar(_directoryOf(name))}',
        ...content(_Names()),
      ];
    }

    return [
      'packages:',
      for (final (index, table)
          in tables.where((table) => chosen.contains(table.id)).indexed)
        ...package(
          table,
          'table',
          (names) => _tables(
            {table.id},
            names,
            indent: '    ',
            explains: index == 0,
          ),
        ),
      for (final bucket in buckets)
        ...package(
          bucket,
          'bucket',
          (names) => _buckets([bucket], names, indent: '    '),
        ),
    ];
  }

  /// The tables of a package with clients for [own], and with the models of
  /// the tables those point at.
  List<String> _tables(
    Set<String> own,
    _Names names, {
    required String indent,
    bool explains = true,
  }) {
    if (own.isEmpty) return const [];
    final needed = _withRelated(own);
    return [
      if (indent.isEmpty) '',
      '${indent}tables:',
      if (explains) ...[
        for (final line in const [
          'A table without `operations` gets get, list, create, update and',
          'delete. There are also upsert, increment, decrement, watch and',
          'operators:',
          '  operations: [get, list, watch]',
        ])
          '$indent  # $line',
      ],
      for (final table in tables)
        if (needed.contains(table.id))
          ..._table(
            table,
            names,
            indent: '$indent  ',
            hasClient: own.contains(table.id),
          ),
    ];
  }

  List<String> _table(
    ServerItem table,
    _Names names, {
    required String indent,
    required bool hasClient,
  }) {
    final relations = [
      for (final column in table.columns)
        if (column.type == 'relationship') column,
    ];
    final unsupported = [
      for (final column in table.columns)
        if (!isSupported(column)) column,
    ];
    // Without a value a row cannot be created, and there is no Dart type to
    // give one in.
    final blocksCreate = unsupported.any(
      (column) =>
          column.isRequired && column.defaultValue == null && !column.isArray,
    );
    final settings = [
      ...names.settingsOf(table),
      if (!hasClient) ...[
        '# Only the models: a relationship of another table points here.',
        'client: false',
      ],
      if (unsupported.isNotEmpty) ...[
        '# Left out, because their types are not supported:',
        for (final column in unsupported)
          '#   ${[
            '${column.key} (${column.type})',
            if (column.isRequired) 'required',
          ].join(', ')}',
        'columns:',
        for (final column in table.columns)
          if (isSupported(column)) '  - ${_scalar(column.key)}',
      ],
      if (hasClient && blocksCreate) ...[
        '# No `create`: a required column is left out.',
        'operations: [get, list, update, delete]',
      ],
    ];
    final examples = [
      if (hasClient && relations.isNotEmpty) ...[
        '# What to read of the related rows: id, all, none or some columns.',
        '# relations:',
        for (final relation in relations)
          '#   ${_scalar(relation.key)}: ${_load(relation)}',
      ],
    ];
    return [
      if (settings.isEmpty && examples.isEmpty)
        '$indent${_scalar(table.id)}: {}'
      else
        '$indent${_scalar(table.id)}:',
      for (final line in [...settings, ...examples]) '$indent  $line',
    ];
  }

  /// An example of what to load over [relation]: the first columns of the
  /// related table.
  String _load(ColumnSchema relation) {
    final columns = tables
        .where((table) => table.id == relation.relatedTable)
        .expand((table) => table.columns)
        .where((column) => column.type != 'relationship' && isSupported(column))
        .take(2)
        .map((column) => _scalar(column.key));
    return columns.isEmpty ? 'all' : '[${columns.join(', ')}]';
  }

  List<String> _buckets(
    List<ServerItem> buckets,
    _Names names, {
    required String indent,
  }) => [
    if (buckets.isNotEmpty) ...[
      if (indent.isEmpty) '',
      '${indent}buckets:',
      for (final bucket in buckets)
        if (names.settingsOf(bucket, isBucket: true) case final settings
            when settings.isNotEmpty) ...[
          '$indent  ${_scalar(bucket.id)}:',
          for (final line in settings) '$indent    $line',
        ] else
          '$indent  ${_scalar(bucket.id)}: {}',
    ],
  ];

  /// [own] with every table their relationships lead to, however far: a
  /// package holds the models of all of them.
  Set<String> _withRelated(Set<String> own) {
    final byId = {for (final table in tables) table.id: table};
    final found = <String>{};
    final open = [...own];
    while (open.isNotEmpty) {
      final id = open.removeLast();
      if (!found.add(id)) continue;
      for (final column in byId[id]?.columns ?? const <ColumnSchema>[]) {
        if (column.relatedTable case final related?
            when byId.containsKey(related)) {
          open.add(related);
        }
      }
    }
    return found;
  }
}

/// The names of the classes of one package.
///
/// The generator makes them of the id. That is not always possible: an id
/// the server made up is no name, an id in the singular gives one name for
/// a row and for the rows, and two ids can come to the same name. The spec
/// then says the names itself.
final class _Names {
  final _taken = <String>{};

  /// The names of [item] as the only one of a package.
  ({String model, String plural}) of(ServerItem item) {
    final source =
        _isMadeUp(item.id) &&
            _isName(pascal(item.name)) &&
            // A name partly in another script would lose that part.
            RegExp(r'^[\x20-\x7e]+$').hasMatch(item.name)
        ? item.name
        : item.id;
    var plural = pascal(source);
    var model = pascal(singular(source));
    if (!_isName(plural) || !_isName(model)) {
      // Nothing here starts a Dart name, so the word for what it is does.
      plural = 'Data$plural';
      model = plural;
    }
    if (model != plural) return (model: model, plural: plural);
    return RegExp(r'(news|series|species)$', caseSensitive: false).hasMatch(
          model,
        )
        ? (model: '${model}Item', plural: plural)
        : (model: model, plural: _pluralOf(model));
  }

  /// The lines of the spec that name the classes of [item], when its id
  /// does not.
  List<String> settingsOf(ServerItem item, {bool isBucket = false}) {
    final names = of(item);
    var (:model, :plural) = names;
    if (isBucket && _isTaken(model, plural)) {
      model = 'Stored$model';
      plural = 'Stored$plural';
    }
    final base = (model, plural);
    for (var number = 2; _isTaken(model, plural); number++) {
      model = '${base.$1}$number';
      plural = '${base.$2}$number';
    }
    _taken.addAll([model, plural]);
    return [
      if (model != pascal(singular(item.id))) 'model: $model',
      if (plural != pascal(item.id)) 'plural: $plural',
    ];
  }

  bool _isTaken(String model, String plural) =>
      _taken.contains(model) || _taken.contains(plural);

  static bool _isName(String name) => RegExp('^[A-Z]').hasMatch(name);

  /// Whether [id] is one `ID.unique()` gives: the time and a random tail.
  static bool _isMadeUp(String id) =>
      RegExp(r'^[0-9a-f]{20,}$').hasMatch(id) || RegExp('^[0-9]').hasMatch(id);

  static String _pluralOf(String word) => switch (word.toLowerCase()) {
    final lower when RegExp(r'[^aeiou]y$').hasMatch(lower) =>
      '${word.substring(0, word.length - 1)}ies',
    final lower when RegExp(r'(s|x|z|ch|sh)$').hasMatch(lower) => '${word}es',
    _ => '${word}s',
  };
}

/// [value] as YAML reads it back: the same text, and text whatever it looks
/// like.
String _scalar(String value) =>
    RegExp(
          r'^(\.{0,2}/|[A-Za-z_$])[\w./$-]*(:[/\w][\w./-]*| \w[\w./$-]*)*$',
        ).hasMatch(value) &&
        !RegExp(
          r'^(true|false|null|yes|no|on|off|y|n)$',
          caseSensitive: false,
        ).hasMatch(value)
    ? value
    : jsonEncode(value);

/// What keeps the packages of [spec] from being generated from [snapshot],
/// if anything.
List<Problem> problemsOf(ProjectSpec spec, Snapshot snapshot) {
  final problems = <Problem>[];
  for (final package in spec.packages) {
    try {
      generate(package, snapshot);
    } on GenerationException catch (error) {
      problems.addAll(error.problems);
    }
  }
  return problems;
}
