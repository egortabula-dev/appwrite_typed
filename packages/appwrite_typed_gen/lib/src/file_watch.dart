import 'dart:io';

/// Waits until a file is not as it was, and returns the paths of those that
/// are not, or nothing to stop watching.
typedef WaitForChange =
    Future<Set<String>> Function(Map<String, FileState> since);

/// Waits until a file is not as it is in [since]: it changed, appeared or is
/// gone. Looks every [interval], for an editor may write a file or put
/// another in its place.
Future<Set<String>> changedFiles(
  Map<String, FileState> since, {
  Duration interval = const Duration(milliseconds: 300),
}) async {
  while (true) {
    await Future<void>.delayed(interval);
    var now = statesOf(since.keys);
    if (_differing(since, now).isEmpty) continue;
    // Whatever writes them may not be through yet.
    while (true) {
      await Future<void>.delayed(interval);
      final later = statesOf(since.keys);
      if (_differing(now, later).isEmpty) break;
      now = later;
    }
    final changed = _differing(since, now);
    if (changed.isNotEmpty) return changed;
  }
}

/// When a file was written last and how long it is, or null when there is
/// none.
typedef FileState = (DateTime, int)?;

/// How the files at [paths] are now.
Map<String, FileState> statesOf(Iterable<String> paths) => {
  for (final path in paths)
    path: switch (FileStat.statSync(path)) {
      FileStat(type: FileSystemEntityType.notFound) => null,
      final stat => (stat.modified, stat.size),
    },
};

Set<String> _differing(
  Map<String, FileState> before,
  Map<String, FileState> after,
) => {
  for (final path in before.keys)
    if (before[path] != after[path]) path,
};
