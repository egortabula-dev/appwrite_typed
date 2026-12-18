import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

void main() {
  test('a whole minute is sent as it is, in UTC', () {
    final at = DateTime.utc(2030, 1, 2, 3, 4);
    expect(scheduledExecutionTime(at), '2030-01-02T03:04:00.000Z');
    expect(scheduledExecutionTime(at.toLocal()), '2030-01-02T03:04:00.000Z');
  });

  test('any other time goes up to the next minute', () {
    for (final at in [
      DateTime.utc(2029, 12, 31, 23, 59, 0, 0, 1),
      DateTime.utc(2029, 12, 31, 23, 59, 59, 999),
    ]) {
      expect(scheduledExecutionTime(at), '2030-01-01T00:00:00.000Z');
    }
  });
}
