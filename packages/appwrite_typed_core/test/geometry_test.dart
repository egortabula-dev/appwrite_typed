import 'dart:convert';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';

final class _Place {}

const _moscow = GeoPoint(longitude: 37.62, latitude: 55.75);
final _line = GeoLine(const [
  GeoPoint(longitude: 0, latitude: 60),
  GeoPoint(longitude: 10, latitude: 60),
]);
final _area = GeoPolygon(const [
  [
    GeoPoint(longitude: 0, latitude: 59),
    GeoPoint(longitude: 1, latitude: 59),
    GeoPoint(longitude: 1, latitude: 61),
    GeoPoint(longitude: 0, latitude: 59),
  ],
]);

void main() {
  group('a geometry is written as the server keeps it:', () {
    test('a point as [longitude, latitude]', () {
      expect(_moscow.toJson(), [37.62, 55.75]);
    });

    test('a line as a list of points', () {
      expect(_line.toJson(), [
        [0, 60],
        [10, 60],
      ]);
    });

    test('a polygon as a list of rings', () {
      expect(_area.toJson(), [
        [
          [0, 59],
          [1, 59],
          [1, 61],
          [0, 59],
        ],
      ]);
    });
  });

  group('a geometry is read back from what the server sends', () {
    test('with whole numbers as doubles', () {
      expect(GeoPoint.fromJson([0, 60]), isA<GeoPoint>());
      expect(GeoPoint.fromJson([0, 60]).longitude, isA<double>());
    });

    for (final geometry in <Geometry>[_moscow, _line, _area]) {
      test('$geometry, by its shape', () {
        expect(Geometry.fromJson(jsonDecode(jsonEncode(geometry))), geometry);
      });
    }

    test('and anything else fails as a format', () {
      expect(() => GeoPoint.fromJson([1]), throwsFormatException);
      expect(() => GeoLine.fromJson('x'), throwsFormatException);
      expect(() => GeoPolygon.fromJson([1, 2, 3]), throwsFormatException);
      expect(() => Geometry.fromJson(null), throwsFormatException);
    });
  });

  test('geometries are equal by their points', () {
    expect(
      GeoLine(const [_moscow, _moscow]),
      GeoLine(const [_moscow, _moscow]),
    );
    expect(
      GeoLine(const [_moscow, _moscow]).hashCode,
      GeoLine(const [_moscow, _moscow]).hashCode,
    );
    expect(_line, isNot(GeoLine(const [_moscow, _moscow])));
  });

  test('the mappers read and write the server form', () {
    expect(const GeoPointMapper().encode(_moscow), [37.62, 55.75]);
    expect(const GeoLineMapper().decode(_line.toJson()), _line);
    expect(const GeoPolygonMapper().decode(_area.toJson()), _area);
  });

  group('a geometry column filters', () {
    const column = GeometryColumn<_Place, GeoPoint>('loc');

    test('by distance in meters', () {
      expect(
        jsonDecode(
          column.distanceLessThan(_moscow, 500).toQuery().toNullable()!,
        ),
        {
          'method': 'distanceLessThan',
          'attribute': 'loc',
          'values': [
            [
              [37.62, 55.75],
              500,
              true,
            ],
          ],
        },
      );
    });

    test('by another geometry', () {
      expect(jsonDecode(column.covers(_area).toQuery().toNullable()!), {
        'method': 'covers',
        'attribute': 'loc',
        'values': [_area.toJson()],
      });
    });

    test('inside a group', () {
      final group = Filter.or<_Place>([
        column.intersects(_line),
        column.isNull(),
      ]);
      expect(jsonDecode(group.toQuery().toNullable()!), {
        'method': 'or',
        'values': [
          {
            'method': 'intersects',
            'attribute': 'loc',
            'values': [_line.toJson()],
          },
          {'method': 'isNull', 'attribute': 'loc'},
        ],
      });
    });

    test('and checks null on a row by itself', () {
      expect(column.isNull().matches({'loc': null}), isTrue);
      expect(
        column.isNotNull().matches({
          'loc': [0, 0],
        }),
        isTrue,
      );
    });
  });
}
