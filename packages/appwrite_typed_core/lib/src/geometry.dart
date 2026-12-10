import 'package:dart_mappable/dart_mappable.dart';

/// A value of a geometry column: a [GeoPoint], a [GeoLine] or a
/// [GeoPolygon].
///
/// Coordinates are longitude first, then latitude, as the server keeps
/// them: `[37.62, 55.75]` is Moscow. The server checks them when it writes a
/// row or reads a filter: a longitude outside -180…180 or a latitude outside
/// -90…90 is refused.
sealed class Geometry {
  const Geometry();

  /// The geometry in [json], as the server sends it: a pair of numbers is a
  /// point, a list of pairs a line, a list of lists of pairs a polygon.
  ///
  /// Throws [FormatException] for anything else.
  factory Geometry.fromJson(Object? json) => switch (json) {
    [num(), num()] => GeoPoint.fromJson(json),
    [List(first: List()), ...] => GeoPolygon.fromJson(json),
    [List(), ...] => GeoLine.fromJson(json),
    _ => throw FormatException('Not a geometry: $json'),
  };

  /// The geometry as the server reads it.
  List<Object> toJson();
}

/// A point: one place on Earth.
final class GeoPoint extends Geometry {
  /// The point at [longitude] and [latitude], in degrees.
  const GeoPoint({required this.longitude, required this.latitude});

  /// The point in [json], `[longitude, latitude]`.
  ///
  /// Throws [FormatException] when [json] is not a pair of numbers.
  factory GeoPoint.fromJson(Object? json) => switch (json) {
    [final num longitude, final num latitude] => GeoPoint(
      longitude: longitude.toDouble(),
      latitude: latitude.toDouble(),
    ),
    _ => throw FormatException('Not a point: $json'),
  };

  /// Degrees east of Greenwich, -180…180.
  final double longitude;

  /// Degrees north of the equator, -90…90.
  final double latitude;

  @override
  List<double> toJson() => [longitude, latitude];

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.longitude == longitude &&
      other.latitude == latitude;

  @override
  int get hashCode => Object.hash(longitude, latitude);

  @override
  String toString() => 'GeoPoint($longitude, $latitude)';
}

/// A line through [points], in their order: a route, a border.
final class GeoLine extends Geometry {
  /// The line through [points]; the server takes two points or more.
  const GeoLine(this.points);

  /// The line in [json], a list of `[longitude, latitude]` pairs.
  ///
  /// Throws [FormatException] when [json] is not one.
  factory GeoLine.fromJson(Object? json) => switch (json) {
    final List<Object?> points => GeoLine(
      points.map(GeoPoint.fromJson).toList(),
    ),
    _ => throw FormatException('Not a line: $json'),
  };

  /// The points, in order.
  final List<GeoPoint> points;

  @override
  List<List<double>> toJson() => [for (final point in points) point.toJson()];

  @override
  bool operator ==(Object other) =>
      other is GeoLine && _samePoints(other.points, points);

  @override
  int get hashCode => Object.hashAll(points);

  @override
  String toString() => 'GeoLine($points)';
}

/// An area bounded by [rings]: the first is the outer border, the others
/// are holes in it.
///
/// A ring is closed: its last point is its first. The server refuses a ring
/// of fewer than four points, the closing one included.
final class GeoPolygon extends Geometry {
  /// The polygon of [rings].
  const GeoPolygon(this.rings);

  /// The polygon in [json], a list of rings of `[longitude, latitude]`
  /// pairs.
  ///
  /// Throws [FormatException] when [json] is not one.
  factory GeoPolygon.fromJson(Object? json) => switch (json) {
    final List<Object?> rings => GeoPolygon([
      for (final ring in rings)
        switch (ring) {
          final List<Object?> points => points.map(GeoPoint.fromJson).toList(),
          _ => throw FormatException('Not a ring of a polygon: $ring'),
        },
    ]),
    _ => throw FormatException('Not a polygon: $json'),
  };

  /// The rings: the outer border first, then the holes.
  final List<List<GeoPoint>> rings;

  @override
  List<List<List<double>>> toJson() => [
    for (final ring in rings) [for (final point in ring) point.toJson()],
  ];

  @override
  bool operator ==(Object other) {
    if (other is! GeoPolygon || other.rings.length != rings.length) {
      return false;
    }
    for (var i = 0; i < rings.length; i++) {
      if (!_samePoints(other.rings[i], rings[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(rings.map(Object.hashAll));

  @override
  String toString() => 'GeoPolygon($rings)';
}

bool _samePoints(List<GeoPoint> a, List<GeoPoint> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Teaches `dart_mappable` to read and write a [GeoPoint].
class GeoPointMapper extends SimpleMapper<GeoPoint> {
  /// Creates a [GeoPointMapper].
  const GeoPointMapper();

  @override
  GeoPoint decode(Object value) => GeoPoint.fromJson(value);

  @override
  Object? encode(GeoPoint self) => self.toJson();
}

/// Teaches `dart_mappable` to read and write a [GeoLine].
class GeoLineMapper extends SimpleMapper<GeoLine> {
  /// Creates a [GeoLineMapper].
  const GeoLineMapper();

  @override
  GeoLine decode(Object value) => GeoLine.fromJson(value);

  @override
  Object? encode(GeoLine self) => self.toJson();
}

/// Teaches `dart_mappable` to read and write a [GeoPolygon].
class GeoPolygonMapper extends SimpleMapper<GeoPolygon> {
  /// Creates a [GeoPolygonMapper].
  const GeoPolygonMapper();

  @override
  GeoPolygon decode(Object value) => GeoPolygon.fromJson(value);

  @override
  Object? encode(GeoPolygon self) => self.toJson();
}
