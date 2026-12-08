import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

void main() {
  final mappers = MapperContainer.globals..use(const OptionMapper());
  bool equal(Option<Object> a, Option<Object> b) =>
      mappers.isEqual(a, b) && mappers.hash(a) == mappers.hash(b);

  test('options that hold equal lists are equal', () {
    expect(equal(const Some([1, 2]), const Some([1, 2])), isTrue);
    expect(equal(const Some(Some([1])), const Some(Some([1]))), isTrue);
    expect(mappers.isEqual(const Some([1, 2]), const Some([2, 1])), isFalse);
  });

  test('options of plain values are compared as before', () {
    expect(equal(const Some('a'), const Some('a')), isTrue);
    expect(equal(const None(), const None()), isTrue);
    expect(mappers.isEqual(const Some('a'), const Some('b')), isFalse);
    expect(mappers.isEqual(const Some('a'), const None()), isFalse);
    expect(mappers.isEqual(const None(), const Some('a')), isFalse);
  });
}
