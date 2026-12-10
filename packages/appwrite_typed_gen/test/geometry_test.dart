import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "stores", "columns": [
    {"key": "name", "type": "varchar", "size": 100, "required": true},
    {"key": "location", "type": "point", "required": true},
    {"key": "pickup", "type": "point", "required": false, "default": [37.62, 55.75]},
    {"key": "route", "type": "linestring", "required": false, "default": [[0, 0], [1, 1]]},
    {"key": "area", "type": "polygon", "required": false, "default": [[[0, 0], [1, 0], [1, 1], [0, 0]]]},
    {"key": "zone", "type": "polygon", "required": false},
    {"key": "rating", "type": "integer", "required": false}
  ]}
 ]}''';

Map<String, String> _generate(String table) => generate(
  Spec.fromYaml('''
appwrite: "2.7"
package:
  name: stores_client
tables:
  stores:
$table
'''),
  Snapshot.fromJson(_snapshot),
);

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.problems.map((problem) => problem.message).join('\n'),
    'message',
    contains(fragment),
  ),
);

String _query(String where) =>
    '''
    queries:
      findStores:
        where:
          - $where
''';

void main() {
  group('a geometry column', () {
    late Map<String, String> files;

    setUpAll(() => files = _generate('    operations: [get, list, create]'));

    test('is read as a point, a line or a polygon', () {
      final model = files['lib/src/models/store_document.dart']!;
      expect(model, contains('final GeoPoint location;'));
      expect(model, contains('final Option<GeoPolygon> zone;'));
      expect(model, contains('GeoPointMapper()'));
      expect(model, contains('GeoLineMapper()'));
      expect(model, contains('GeoPolygonMapper()'));
    });

    test('keeps its default as a constant', () {
      final model = files['lib/src/models/store_document.dart']!;
      expect(
        model,
        contains(
          'this.pickup = const GeoPoint(longitude: 37.62, latitude: 55.75)',
        ),
      );
      expect(model, contains('this.route = const GeoLine(['));
      expect(model, contains('GeoPoint(longitude: 1.0, latitude: 1.0)'));
      expect(model, contains('this.area = const GeoPolygon(['));
    });

    test('is written by the payload with its mapper', () {
      final payload = files['lib/src/models/store_create_payload.dart']!;
      expect(payload, contains('required this.location'));
      expect(payload, contains('GeoPointMapper()'));
    });

    test('has a reference that filters by geometry', () {
      expect(
        files['lib/src/models/store_fields.dart'],
        contains("GeometryColumn<StoreDocument, GeoPoint>('location')"),
      );
    });
  });

  group('a named query', () {
    String client(String where) =>
        _generate(_query(where))['lib/src/stores_client.dart']!;

    test('compares with a geometry of any shape', () {
      final code = client(r'zone covers $point');
      expect(code, contains('required Geometry point,'));
      expect(code, contains('StoreFields.zone.covers(point)'));
    });

    test('takes a distance as a parameter or in meters', () {
      final code = client(r'location distanceLessThan $point $meters');
      expect(code, contains('required double meters,'));
      expect(
        code,
        contains('StoreFields.location.distanceLessThan(point, meters)'),
      );
      expect(
        client(r'location distanceGreaterThan $point 1500'),
        contains('StoreFields.location.distanceGreaterThan(point, 1500)'),
      );
    });

    test('leaves out a filter whose optional geometry is not given', () {
      final code = client(r'route intersects $?area');
      expect(code, contains('Option<Geometry> area = const Option.none(),'));
      expect(code, contains('if (area case Some(value: final area))'));
      expect(code, contains('StoreFields.route.intersects(area),'));
    });

    test('checks a geometry for a value', () {
      expect(client('zone isNull'), contains('StoreFields.zone.isNull()'));
    });
  });

  group('stops', () {
    test('a geometry written in the spec', () {
      expect(
        () => _generate(_query('location covers here')),
        _fails('a geometry cannot be written in the spec'),
      );
    });

    test('a distance without a distance, or one that is not a number', () {
      expect(
        () => _generate(_query(r'location distanceLessThan $point')),
        _fails(r'is written `location distanceLessThan $point $meters`'),
      );
      expect(
        () => _generate(_query(r'location distanceLessThan $point far')),
        _fails('`far` is not a distance in meters'),
      );
      expect(
        () => _generate(_query(r'location distanceLessThan $point -5')),
        _fails('`-5` is not a distance in meters'),
      );
    });

    test('a geometry filter on another column', () {
      expect(
        () => _generate(_query(r'rating covers $point')),
        _fails('`covers` compares geometries, and `rating` is an integer'),
      );
    });

    test('an operator of values on a geometry', () {
      expect(
        () => _generate(_query(r'location == $point')),
        _fails('`==` does not work on `location`, which is a geometry'),
      );
    });

    test('a sort by a geometry', () {
      expect(
        () => _generate('''
    queries:
      findStores:
        orderBy:
          - location
'''),
        _fails('rows cannot be sorted by `location`, which is a geometry'),
      );
    });

    test('a geometry filter in a stream', () {
      expect(
        () => _generate(r'''
    operations: [list, watch]
    streams:
      watchNear:
        where:
          - location distanceLessThan $point $meters
'''),
        _fails('Realtime does not take `distanceLessThan`'),
      );
    });

    test('a geometry filter in the `where` of the table', () {
      expect(
        () => _generate(r'''
    where:
      - zone covers $point
'''),
        _fails('`covers` does not work on `zone`'),
      );
    });

    test('a geometry in `by`', () {
      expect(
        () => _generate('''
    queries:
      getStore:
        by: location
'''),
        _fails('`location` is a geometry'),
      );
    });

    test('a geometry in an aggregate other than count', () {
      expect(
        () => _generate('''
    aggregates:
      getStats:
        model: Stats
        select: {most: max(location)}
'''),
        _fails('`max` cannot be applied to the geometry `location`'),
      );
      expect(
        () => _generate('''
    aggregates:
      getStats:
        model: Stats
        groupBy: [location]
        select: {count: count(*)}
'''),
        _fails('cannot group by `location`'),
      );
    });
  });
}
