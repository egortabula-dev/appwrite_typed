/// A route path such as `/reports/:reportId`, split into segments.
///
/// A segment is either static, compared as it is, or a parameter written
/// `:name`, which takes any one non-empty segment. A trailing slash is
/// ignored, and `/` is the pattern with no segments.
final class PathPattern {
  const PathPattern._(this.segments);

  /// Parses [path]; throws [ArgumentError] when it is not a valid pattern.
  factory PathPattern.parse(String path) {
    if (!path.startsWith('/')) {
      throw ArgumentError.value(path, 'path', 'must start with "/"');
    }
    final parts = _split(path);
    final segments = <PathSegment>[];
    final names = <String>{};
    for (final part in parts) {
      if (part.isEmpty) {
        throw ArgumentError.value(path, 'path', 'has an empty segment');
      }
      if (part.startsWith(':')) {
        final name = part.substring(1);
        if (!_name.hasMatch(name)) {
          throw ArgumentError.value(
            path,
            'path',
            'has a parameter "$part" whose name is not a Dart identifier',
          );
        }
        if (!names.add(name)) {
          throw ArgumentError.value(
            path,
            'path',
            'has the parameter "$name" twice',
          );
        }
        segments.add(PathSegment._(name, isParam: true));
      } else {
        if (part.contains(_reserved)) {
          throw ArgumentError.value(
            path,
            'path',
            'has "$part": write a static segment as it is decoded, without '
                '"%", "?", "#" or "*"',
          );
        }
        segments.add(PathSegment._(part, isParam: false));
      }
    }
    return PathPattern._(List.unmodifiable(segments));
  }

  static final _name = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');
  static final _reserved = RegExp(r'[%?#*]');

  /// The segments, in order.
  final List<PathSegment> segments;

  /// The pattern as written, normalised: `/reports/:reportId`.
  String get source =>
      segments.isEmpty ? '/' : segments.map((segment) => '/$segment').join();

  /// The pattern with parameter names left out, so that `/a/:x` and `/a/:y`,
  /// which match the same paths, have the same shape.
  String get shape => segments.isEmpty
      ? '/'
      : segments
            .map((segment) => segment.isParam ? '/:' : '/${segment.value}')
            .join();

  /// This pattern under [prefix]; throws [ArgumentError] when the two use
  /// the same parameter name.
  PathPattern under(PathPattern prefix) {
    final names = {
      for (final segment in prefix.segments)
        if (segment.isParam) segment.value,
    };
    for (final segment in segments) {
      if (segment.isParam && !names.add(segment.value)) {
        throw ArgumentError(
          'The pattern $this has the parameter "${segment.value}", which '
          'its prefix $prefix has too.',
        );
      }
    }
    return PathPattern._(List.unmodifiable([...prefix.segments, ...segments]));
  }

  /// The parameters when [path], already split and decoded, matches this
  /// pattern; null when it does not.
  Map<String, String>? match(List<String> path) {
    if (path.length != segments.length) return null;
    final params = <String, String>{};
    for (var i = 0; i < path.length; i++) {
      final segment = segments[i];
      if (segment.isParam) {
        if (path[i].isEmpty) return null;
        params[segment.value] = path[i];
      } else if (segment.value != path[i]) {
        return null;
      }
    }
    return params;
  }

  /// Orders patterns that match the same path, the more specific first: at
  /// the first segment where they differ, a static one wins over a
  /// parameter.
  static int bySpecificity(PathPattern a, PathPattern b) {
    for (var i = 0; i < a.segments.length && i < b.segments.length; i++) {
      final param = a.segments[i].isParam;
      if (param != b.segments[i].isParam) return param ? 1 : -1;
    }
    return 0;
  }

  /// Splits a request [path] into decoded segments; throws [FormatException]
  /// when a segment is not valid percent-encoding.
  static List<String> splitPath(String path) => [
    for (final part in _split(path)) _decode(part),
  ];

  static String _decode(String part) {
    try {
      return Uri.decodeComponent(part);
    } on ArgumentError {
      throw FormatException('Malformed percent-encoding', part);
    }
  }

  static List<String> _split(String path) {
    var trimmed = path.startsWith('/') ? path.substring(1) : path;
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed.isEmpty ? const [] : trimmed.split('/');
  }

  @override
  String toString() => source;
}

/// One segment of a [PathPattern].
final class PathSegment {
  const PathSegment._(this.value, {required this.isParam});

  /// The text of a static segment, or the name of a parameter.
  final String value;

  /// Whether this segment is a parameter.
  final bool isParam;

  @override
  String toString() => isParam ? ':$value' : value;
}
