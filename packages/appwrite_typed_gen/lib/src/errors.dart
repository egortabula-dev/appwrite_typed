import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:source_span/source_span.dart';

/// One thing that is wrong in the spec or the schema.
final class Problem {
  /// Creates a [Problem].
  const Problem(this.message, {this.span, this.hint});

  /// What is wrong and where, in words.
  final String message;

  /// The place in the spec file, when the problem has one.
  final SourceSpan? span;

  /// What would most likely fix it, such as the key that was meant.
  final String? hint;
}

/// A problem in the spec or the schema that makes generation impossible.
class GenerationException implements Exception {
  /// Creates a [GenerationException].
  const GenerationException(this.message, {this.span, this.hint});

  /// What is wrong and where.
  final String message;

  /// The place in the spec file, when the problem has one.
  final SourceSpan? span;

  /// What would most likely fix it.
  final String? hint;

  /// Everything that is wrong: one problem, unless this is a
  /// [GenerationErrors].
  List<Problem> get problems => [Problem(message, span: span, hint: hint)];

  @override
  String toString() => message;
}

/// Several problems found in one run.
final class GenerationErrors extends GenerationException {
  /// Creates a [GenerationErrors] of [problems], which is not empty.
  GenerationErrors(this.problems)
    : super(problems.map((problem) => problem.message).join('\n'));

  @override
  final List<Problem> problems;
}

/// The words that name a part of the spec in a message, with its place in
/// the file.
///
/// It is written into a message as its [label], so a message reads the same
/// whether or not the place is known.
final class At {
  /// Creates an [At].
  const At(this.label, [this.span]);

  /// The name of the part, such as ``Query `orders.unpaid` ``.
  final String label;

  /// The place of the part in the spec file.
  final SourceSpan? span;

  /// The same part, pointing at a [narrower] place inside it when there is
  /// one.
  At at(SourceSpan? narrower) => At(label, narrower ?? span);

  @override
  String toString() => label;
}

/// Collects the problems of the parts of a spec that are read or resolved
/// independently, so that one run reports all of them.
final class Problems {
  final _found = <Problem>[];

  /// Whether a problem was found.
  bool get isNotEmpty => _found.isNotEmpty;

  /// Records a problem that does not stop the part it was found in.
  void add(Problem problem) => _found.add(problem);

  /// Runs [part], which reads or resolves one independent part of the spec.
  ///
  /// A problem ends that part only: it is recorded and null is returned. The
  /// parts that depend on this one must not run then, which is what
  /// [throwIfAny] is for.
  T? guard<T>(T Function() part) {
    try {
      return part();
    } on GenerationException catch (error) {
      _found.addAll(error.problems);
      return null;
    }
  }

  /// Stops the run when a problem was found: what comes next would be built
  /// on parts that are missing.
  void throwIfAny() {
    if (_found.isEmpty) return;
    final seen = <(String, int?)>{};
    final unique = [
      for (final problem in _found)
        if (seen.add((problem.message, problem.span?.start.offset))) problem,
    ];
    // In the order of the file; the ones without a place come last, in the
    // order they were found.
    final ordered = [
      ...unique.where((problem) => problem.span != null).toList()..sort(
        (a, b) => a.span!.start.offset.compareTo(b.span!.start.offset),
      ),
      ...unique.where((problem) => problem.span == null),
    ];
    throw ordered.length == 1
        ? GenerationException(
            ordered.single.message,
            span: ordered.single.span,
            hint: ordered.single.hint,
          )
        : GenerationErrors(ordered);
  }
}

/// The one of [candidates] that [word] is most likely a misspelling of, or
/// null when none is close or two are equally close.
String? nearest(String word, Iterable<String> candidates) {
  final limit = max(1, word.length ~/ 3);
  String? best;
  var bestDistance = limit + 1;
  var isTied = false;
  for (final candidate in candidates.toSet()) {
    final distance = _distance(word.toLowerCase(), candidate.toLowerCase());
    if (distance < bestDistance) {
      best = candidate;
      bestDistance = distance;
      isTied = false;
    } else if (distance == bestDistance) {
      isTied = true;
    }
  }
  return bestDistance > limit || isTied ? null : best;
}

/// The hint that names the [nearest] of [candidates] to [word], if any.
String? didYouMean(String word, Iterable<String> candidates) =>
    switch (nearest(word, candidates)) {
      final String found => 'Did you mean `$found`?',
      null => null,
    };

/// How many single-character edits turn [a] into [b], where swapping two
/// neighbours counts as one.
int _distance(String a, String b) {
  var beforePrevious = List.filled(b.length + 1, 0);
  var previous = List.generate(b.length + 1, (index) => index);
  for (var i = 1; i <= a.length; i++) {
    final current = List.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      current[j] = [
        previous[j] + 1,
        current[j - 1] + 1,
        previous[j - 1] + cost,
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1])
          beforePrevious[j - 2] + 1,
      ].reduce(min);
    }
    beforePrevious = previous;
    previous = current;
  }
  return previous[b.length];
}

/// Writes [problems] for a person to read: each with its place in the file
/// and the line it is on, when it has a place, then how many there are, when
/// there are several.
String renderProblems(List<Problem> problems, {bool color = false}) => [
  for (final problem in problems)
    [
      switch (problem.span) {
        final SourceSpan span => [
          switch (span.sourceUrl) {
            final Uri url => '${p.prettyUri(url)}:',
            null => '',
          },
          '${span.start.line + 1}:${span.start.column + 1}: ',
          '${problem.message}\n',
          span.highlight(color: color),
        ].join(),
        null => problem.message,
      },
      ?problem.hint,
      if (problems.length > 1) '',
    ].join('\n'),
  if (problems.length > 1) '${problems.length} errors.',
].join('\n');
