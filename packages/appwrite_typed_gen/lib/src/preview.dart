import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// A style of the text in a terminal.
enum Ink {
  /// What heads a list.
  bold(1),

  /// What goes away.
  red(31),

  /// What is new.
  green(32),

  /// What becomes different.
  yellow(33),

  /// Where in a file a change is.
  cyan(36);

  const Ink(this._code);

  final int _code;

  /// [text] in this style.
  String call(String text) => '\x1b[${_code}m$text\x1b[0m';
}

/// What a run of `generate` would do to a file.
enum FileChangeKind {
  /// The file is not there yet.
  added(Ink.green),

  /// The file is there with another content.
  changed(Ink.yellow),

  /// The file is in a directory a run replaces, such as the `lib` of a
  /// client, and the spec does not give it.
  removed(Ink.red);

  const FileChangeKind(this.ink);

  /// The style the change is shown in.
  final Ink ink;
}

/// A file of a generated package that a run of `generate` would change.
final class FileChange {
  /// A change of the file at [path].
  const FileChange(this.kind, this.path, {this.before, this.after});

  /// What would happen to the file.
  final FileChangeKind kind;

  /// The path relative to the package, with `/` on every system.
  final String path;

  /// What is on the disk: null when there is no file, or it is not text.
  final String? before;

  /// What would be written: null when the file would be removed.
  final String? after;

  /// The change as a unified diff that `git apply` takes, where [root] is the
  /// path of the package from the directory the diff is applied in. With
  /// [color] it is for a person at a terminal.
  String diff(String root, {bool color = false}) {
    String paint(Ink? ink, String line) =>
        color && ink != null ? ink(line) : line;
    final name = p.posix.normalize(p.posix.join(root, path));
    if (before == null && kind != FileChangeKind.added) {
      return '${paint(Ink.bold, 'Binary file $name differs')}\n';
    }
    return [
      for (final line in [
        'diff --git a/$name b/$name',
        if (kind == FileChangeKind.added) 'new file mode 100644',
        if (kind == FileChangeKind.removed) 'deleted file mode 100644',
        '--- ${kind == FileChangeKind.added ? '/dev/null' : 'a/$name'}',
        '+++ ${kind == FileChangeKind.removed ? '/dev/null' : 'b/$name'}',
      ])
        paint(Ink.bold, line),
      for (final line in diffHunks(before ?? '', after ?? '').split('\n'))
        paint(switch (line.isEmpty ? '' : line[0]) {
          '@' => Ink.cyan,
          '+' => Ink.green,
          '-' => Ink.red,
          _ => null,
        }, line),
    ].join('\n');
  }
}

/// What writing [files] would change in the package at [output].
///
/// A file of [scaffold] is written only when it is not there, so it is
/// `added` or nothing. A file in one of the [owned] directories that [files]
/// does not give is `removed`.
///
/// What `build_runner` writes next to the files is not looked at: the
/// generator does not know its content. Neither are hidden files, such as the
/// ones a file manager leaves.
List<FileChange> changesOf(
  String output,
  Map<String, String> files, {
  Map<String, String> scaffold = const {},
  List<String> owned = const ['lib'],
}) {
  final changes = <FileChange>[];
  for (final MapEntry(key: path, value: after) in files.entries) {
    final file = File(p.join(output, path));
    if (!file.existsSync()) {
      changes.add(FileChange(FileChangeKind.added, path, after: after));
      continue;
    }
    final before = _read(file);
    if (before == after) continue;
    changes.add(
      FileChange(FileChangeKind.changed, path, before: before, after: after),
    );
  }
  for (final MapEntry(key: path, value: after) in scaffold.entries) {
    if (File(p.join(output, path)).existsSync()) continue;
    changes.add(FileChange(FileChangeKind.added, path, after: after));
  }
  for (final directory in owned.map((dir) => Directory(p.join(output, dir)))) {
    if (!directory.existsSync()) continue;
    for (final file in directory.listSync(recursive: true).whereType<File>()) {
      final parts = p.split(p.relative(file.path, from: output));
      final path = p.posix.joinAll(parts);
      if (files.containsKey(path) ||
          path.endsWith('.mapper.dart') ||
          parts.any((part) => part.startsWith('.'))) {
        continue;
      }
      changes.add(
        FileChange(FileChangeKind.removed, path, before: _read(file)),
      );
    }
  }
  return changes..sort((a, b) => a.path.compareTo(b.path));
}

/// The text of [file], or null when it is not text. A checkout on Windows may
/// end the lines in its own way, which is not a difference.
String? _read(File file) {
  try {
    return utf8.decode(file.readAsBytesSync()).replaceAll('\r\n', '\n');
  } on FormatException {
    return null;
  }
}

/// The hunks of the unified diff from [before] to [after], with three lines
/// around each change. Empty when the two are the same.
String diffHunks(String before, String after) {
  const context = 3;
  final edits = _edits(_lines(before), _lines(after));
  final out = StringBuffer();
  // The lines of each text that come before the edit at `index`.
  var index = 0;
  var oldLine = 0;
  var newLine = 0;
  while (true) {
    final first = edits.indexWhere((edit) => edit.sign != ' ', index);
    if (first < 0) return '$out';
    final start = math.max(index, first - context);
    oldLine += start - index;
    newLine += start - index;
    // The hunk goes on while the next change is close enough for the lines
    // around the two to meet.
    var last = first;
    for (var i = first + 1; i < edits.length; i++) {
      if (edits[i].sign == ' ') continue;
      if (i - last - 1 > 2 * context) break;
      last = i;
    }
    final end = math.min(edits.length, last + 1 + context);
    final hunk = edits.sublist(start, end);
    final oldCount = hunk.where((edit) => edit.sign != '+').length;
    final newCount = hunk.where((edit) => edit.sign != '-').length;
    // An empty side is numbered by the line before it.
    out.writeln(
      '@@ -${oldCount == 0 ? oldLine : oldLine + 1},$oldCount '
      '+${newCount == 0 ? newLine : newLine + 1},$newCount @@',
    );
    for (final (:sign, :line) in hunk) {
      out.write('$sign$line');
      if (!line.endsWith('\n')) {
        out.write('\n\\ No newline at end of file\n');
      }
    }
    index = end;
    oldLine += oldCount;
    newLine += newCount;
  }
}

/// The lines of [text], each with the line break that ends it.
List<String> _lines(String text) => [
  for (final match in RegExp(r'[^\n]*\n|[^\n]+$').allMatches(text)) match[0]!,
];

typedef _Edit = ({String sign, String line});

/// The shortest way from [before] to [after], line by line, by the algorithm
/// of Myers.
List<_Edit> _edits(List<String> before, List<String> after) {
  if (before.isEmpty) {
    return [for (final line in after) (sign: '+', line: line)];
  }
  if (after.isEmpty) {
    return [for (final line in before) (sign: '-', line: line)];
  }
  final n = before.length;
  final m = after.length;
  // How far into `before` each diagonal got, and that state at the start of
  // every round, to walk back through.
  // Diagonal `k` is at `k + middle`; round `d` needs those up to `d` away.
  final middle = n + m + 1;
  final reach = Int32List(2 * middle + 1);
  final rounds = <Int32List>[];
  search:
  for (var d = 0; d <= n + m; d++) {
    rounds.add(reach.sublist(middle - d - 1, middle + d + 2));
    for (var k = -d; k <= d; k += 2) {
      var x = _isInsert(reach, middle, k, d)
          ? reach[middle + k + 1]
          : reach[middle + k - 1] + 1;
      while (x < n && x - k < m && before[x] == after[x - k]) {
        x++;
      }
      reach[middle + k] = x;
      if (x >= n && x - k >= m) break search;
    }
  }
  final edits = <_Edit>[];
  var x = n;
  var y = m;
  for (var d = rounds.length - 1; d >= 0; d--) {
    final round = rounds[d];
    final k = x - y;
    final from = _isInsert(round, d + 1, k, d) ? k + 1 : k - 1;
    final fromX = round[d + 1 + from];
    final fromY = fromX - from;
    while (x > fromX && y > fromY && x > 0 && y > 0) {
      edits.add((sign: ' ', line: before[--x]));
      y--;
    }
    if (d == 0) break;
    edits.add(
      from == k + 1
          ? (sign: '+', line: after[fromY])
          : (sign: '-', line: before[fromX]),
    );
    x = fromX;
    y = fromY;
  }
  return edits.reversed.toList();
}

/// Whether round [d] comes to the diagonal [k] by a line of the new text.
/// Diagonal 0 is at [middle] of [reach].
bool _isInsert(Int32List reach, int middle, int k, int d) =>
    k == -d || (k != d && reach[middle + k - 1] < reach[middle + k + 1]);
