// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'upsert_product_exception.dart';

class UpsertProductExceptionMapper
    extends ClassMapperBase<UpsertProductException> {
  UpsertProductExceptionMapper._();

  static UpsertProductExceptionMapper? _instance;
  static UpsertProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductExceptionMapper._());
      UpsertProductNoConnectionMapper.ensureInitialized();
      UpsertProductTimedOutMapper.ensureInitialized();
      UpsertProductInvalidOperatorMapper.ensureInitialized();
      UpsertProductInvalidValueMapper.ensureInitialized();
      UpsertProductUniqueViolationMapper.ensureInitialized();
      UpsertProductForbiddenMapper.ensureInitialized();
      UpsertProductRejectedMapper.ensureInitialized();
      UpsertProductMalformedRowMapper.ensureInitialized();
      UpsertProductRateLimitedMapper.ensureInitialized();
      UpsertProductServerErrorMapper.ensureInitialized();
      UpsertProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductException';

  @override
  final MappableFields<UpsertProductException> fields = const {};

  static UpsertProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpsertProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductExceptionMappable {}

class UpsertProductNoConnectionMapper
    extends ClassMapperBase<UpsertProductNoConnection> {
  UpsertProductNoConnectionMapper._();

  static UpsertProductNoConnectionMapper? _instance;
  static UpsertProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductNoConnectionMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductNoConnection';

  @override
  final MappableFields<UpsertProductNoConnection> fields = const {};

  static UpsertProductNoConnection _instantiate(DecodingData data) {
    return UpsertProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductNoConnectionMappable {
  @override
  String toString() {
    return UpsertProductNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpsertProductNoConnection,
    );
  }
}

class UpsertProductTimedOutMapper
    extends ClassMapperBase<UpsertProductTimedOut> {
  UpsertProductTimedOutMapper._();

  static UpsertProductTimedOutMapper? _instance;
  static UpsertProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductTimedOutMapper._());
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductTimedOut';

  @override
  final MappableFields<UpsertProductTimedOut> fields = const {};

  static UpsertProductTimedOut _instantiate(DecodingData data) {
    return UpsertProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductTimedOutMappable {
  @override
  String toString() {
    return UpsertProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpsertProductTimedOut,
    );
  }
}

class UpsertProductInvalidOperatorMapper
    extends ClassMapperBase<UpsertProductInvalidOperator> {
  UpsertProductInvalidOperatorMapper._();

  static UpsertProductInvalidOperatorMapper? _instance;
  static UpsertProductInvalidOperatorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductInvalidOperatorMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductInvalidOperator';

  static OperatorProblem _$problem(UpsertProductInvalidOperator v) => v.problem;
  static const Field<UpsertProductInvalidOperator, OperatorProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpsertProductInvalidOperator> fields = const {
    #problem: _f$problem,
  };

  static UpsertProductInvalidOperator _instantiate(DecodingData data) {
    return UpsertProductInvalidOperator(data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductInvalidOperatorMappable {
  @override
  String toString() {
    return UpsertProductInvalidOperatorMapper.ensureInitialized()
        .stringifyValue(this as UpsertProductInvalidOperator);
  }
}

class UpsertProductInvalidValueMapper
    extends ClassMapperBase<UpsertProductInvalidValue> {
  UpsertProductInvalidValueMapper._();

  static UpsertProductInvalidValueMapper? _instance;
  static UpsertProductInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductInvalidValueMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductInvalidValue';

  static String _$column(UpsertProductInvalidValue v) => v.column;
  static const Field<UpsertProductInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpsertProductInvalidValue v) => v.problem;
  static const Field<UpsertProductInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpsertProductInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpsertProductInvalidValue _instantiate(DecodingData data) {
    return UpsertProductInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductInvalidValueMappable {
  @override
  String toString() {
    return UpsertProductInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpsertProductInvalidValue,
    );
  }
}

class UpsertProductUniqueViolationMapper
    extends ClassMapperBase<UpsertProductUniqueViolation> {
  UpsertProductUniqueViolationMapper._();

  static UpsertProductUniqueViolationMapper? _instance;
  static UpsertProductUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductUniqueViolationMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductUniqueViolation';

  @override
  final MappableFields<UpsertProductUniqueViolation> fields = const {};

  static UpsertProductUniqueViolation _instantiate(DecodingData data) {
    return UpsertProductUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductUniqueViolationMappable {
  @override
  String toString() {
    return UpsertProductUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as UpsertProductUniqueViolation);
  }
}

class UpsertProductForbiddenMapper
    extends ClassMapperBase<UpsertProductForbidden> {
  UpsertProductForbiddenMapper._();

  static UpsertProductForbiddenMapper? _instance;
  static UpsertProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductForbiddenMapper._());
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductForbidden';

  @override
  final MappableFields<UpsertProductForbidden> fields = const {};

  static UpsertProductForbidden _instantiate(DecodingData data) {
    return UpsertProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductForbiddenMappable {
  @override
  String toString() {
    return UpsertProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpsertProductForbidden,
    );
  }
}

class UpsertProductRejectedMapper
    extends ClassMapperBase<UpsertProductRejected> {
  UpsertProductRejectedMapper._();

  static UpsertProductRejectedMapper? _instance;
  static UpsertProductRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductRejectedMapper._());
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductRejected';

  static Option<String> _$message(UpsertProductRejected v) => v.message;
  static const Field<UpsertProductRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpsertProductRejected> fields = const {
    #message: _f$message,
  };

  static UpsertProductRejected _instantiate(DecodingData data) {
    return UpsertProductRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductRejectedMappable {
  @override
  String toString() {
    return UpsertProductRejectedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductRejected,
    );
  }
}

class UpsertProductMalformedRowMapper
    extends ClassMapperBase<UpsertProductMalformedRow> {
  UpsertProductMalformedRowMapper._();

  static UpsertProductMalformedRowMapper? _instance;
  static UpsertProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductMalformedRowMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductMalformedRow';

  static MappingFailure _$failure(UpsertProductMalformedRow v) => v.failure;
  static const Field<UpsertProductMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<UpsertProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpsertProductMalformedRow _instantiate(DecodingData data) {
    return UpsertProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductMalformedRowMappable {
  @override
  String toString() {
    return UpsertProductMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpsertProductMalformedRow,
    );
  }
}

class UpsertProductRateLimitedMapper
    extends ClassMapperBase<UpsertProductRateLimited> {
  UpsertProductRateLimitedMapper._();

  static UpsertProductRateLimitedMapper? _instance;
  static UpsertProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductRateLimitedMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductRateLimited';

  @override
  final MappableFields<UpsertProductRateLimited> fields = const {};

  static UpsertProductRateLimited _instantiate(DecodingData data) {
    return UpsertProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductRateLimitedMappable {
  @override
  String toString() {
    return UpsertProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductRateLimited,
    );
  }
}

class UpsertProductServerErrorMapper
    extends ClassMapperBase<UpsertProductServerError> {
  UpsertProductServerErrorMapper._();

  static UpsertProductServerErrorMapper? _instance;
  static UpsertProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductServerErrorMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductServerError';

  static int _$statusCode(UpsertProductServerError v) => v.statusCode;
  static const Field<UpsertProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpsertProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpsertProductServerError _instantiate(DecodingData data) {
    return UpsertProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductServerErrorMappable {
  @override
  String toString() {
    return UpsertProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpsertProductServerError,
    );
  }
}

class UpsertProductUnexpectedMapper
    extends ClassMapperBase<UpsertProductUnexpected> {
  UpsertProductUnexpectedMapper._();

  static UpsertProductUnexpectedMapper? _instance;
  static UpsertProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductUnexpectedMapper._(),
      );
      UpsertProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductUnexpected';

  static Object _$error(UpsertProductUnexpected v) => v.error;
  static const Field<UpsertProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpsertProductUnexpected v) => v.stackTrace;
  static const Field<UpsertProductUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpsertProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpsertProductUnexpected _instantiate(DecodingData data) {
    return UpsertProductUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductUnexpectedMappable {
  @override
  String toString() {
    return UpsertProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductUnexpected,
    );
  }
}

