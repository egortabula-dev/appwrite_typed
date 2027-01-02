import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:dart_mappable/src/mapper_utils.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// An enum of an application: it knows nothing of Appwrite.
enum _Status { draft, pending }

/// Another one, for which the application has a mapper of its own.
enum _Size { small, large }

final class _SizeMapper extends SimpleMapper<_Size> {
  const _SizeMapper();

  @override
  _Size decode(Object value) => _Size.values.byName('$value');

  @override
  Object encode(_Size self) => 'app:${self.name}';
}

String _statusValue(_Status value) => switch (value) {
  _Status.draft => 'draft',
  _Status.pending => 'in-progress',
};

String _sizeValue(_Size value) => value.name;

const _status = OwnEnumHook(_Status.values, _statusValue);
const _size = OwnEnumHook(_Size.values, _sizeValue);

void main() {
  final mappers = MapperContainer.globals
    ..useAll(const [OptionMapper(), EnumValueMapper(), _SizeMapper()]);
  final decoding = DecodingContext();
  final encoding = EncodingContext();

  T read<T>(Object? value, [MappingHook hook = _status]) =>
      decoding.$dec<T>(value, 'status', hook);
  Object? write<T>(T value, [MappingHook hook = _status]) =>
      encoding.$enc<T>(value, 'status', null, hook);

  group('a read', () {
    test('gives the constant the value stands for', () {
      expect(
        read<Option<EnumValue<_Status>>>('in-progress'),
        const Some(KnownValue(_Status.pending)),
      );
      expect(
        read<EnumValue<_Status>>('draft'),
        const KnownValue(_Status.draft),
      );
    });

    test('keeps a value no constant stands for', () {
      const unknown = UnknownValue<_Status>('archived');
      expect(read<EnumValue<_Status>>('archived'), unknown);
      expect(read<EnumValue<_Status>>('pending'), isA<UnknownValue<_Status>>());
      expect(read<List<EnumValue<_Status>>>(['draft', 'archived']), const [
        KnownValue(_Status.draft),
        unknown,
      ]);
    });

    test('takes nothing for no value, and refuses what is not text', () {
      expect(read<Option<EnumValue<_Status>>?>(null), isNull);
      expect(() => read<EnumValue<_Status>>(1), throwsA(isA<Exception>()));
    });
  });

  group('a write', () {
    test('sends the value on the server', () {
      expect(write(_Status.pending), 'in-progress');
      expect(write<Option<_Status>>(const Some(_Status.draft)), 'draft');
      expect(
        write<Option<Option<_Status>>>(const Some(Some(_Status.pending))),
        'in-progress',
      );
      expect(write<Option<Option<_Status>>>(const Some(None())), isNull);
    });

    test('leaves an untouched column out', () {
      for (final value in [
        write<Option<_Status>>(const None()),
        write<Option<Option<_Status>>>(const None()),
      ]) {
        expect(
          const OptionHook().afterEncode(<String, dynamic>{'status': value}),
          isEmpty,
        );
      }
    });

    test('sends back the values it was read with', () {
      const list = [KnownValue(_Status.pending), UnknownValue<_Status>('x')];
      expect(write<List<EnumValue<_Status>>>(list), ['in-progress', 'x']);
      expect(write<Option<List<EnumValue<_Status>>>>(const Some(list)), [
        'in-progress',
        'x',
      ]);
      expect(write<EnumValue<_Status>>(const UnknownValue<_Status>('x')), 'x');
    });
  });

  test('a mapper the application has for the enum is not used or replaced', () {
    expect(
      read<Option<EnumValue<_Size>>>('large', _size),
      const Some(KnownValue(_Size.large)),
    );
    expect(write(_Size.large, _size), 'large');
    expect(write<Option<_Size>>(const Some(_Size.small), _size), 'small');
    expect(mappers.toValue<_Size>(_Size.large), 'app:large');
  });

  test('a filter on an array sends the value on the server', () {
    const column = ListColumn<Object, _Status>('history', _statusValue);
    expect(column.encode(_Status.pending), 'in-progress');
  });
}
