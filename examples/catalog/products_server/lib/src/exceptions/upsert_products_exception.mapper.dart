// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'upsert_products_exception.dart';

class UpsertProductsExceptionMapper
    extends ClassMapperBase<UpsertProductsException> {
  UpsertProductsExceptionMapper._();

  static UpsertProductsExceptionMapper? _instance;
  static UpsertProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsExceptionMapper._(),
      );
      UpsertProductsNoConnectionMapper.ensureInitialized();
      UpsertProductsTimedOutMapper.ensureInitialized();
      UpsertProductsTooManyRowsMapper.ensureInitialized();
      UpsertProductsInvalidValueMapper.ensureInitialized();
      UpsertProductsUniqueViolationMapper.ensureInitialized();
      UpsertProductsAlreadyExistsMapper.ensureInitialized();
      UpsertProductsForbiddenMapper.ensureInitialized();
      UpsertProductsRejectedMapper.ensureInitialized();
      UpsertProductsRateLimitedMapper.ensureInitialized();
      UpsertProductsServerErrorMapper.ensureInitialized();
      UpsertProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsException';

  @override
  final MappableFields<UpsertProductsException> fields = const {};

  static UpsertProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpsertProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsExceptionMappable {}

class UpsertProductsNoConnectionMapper
    extends ClassMapperBase<UpsertProductsNoConnection> {
  UpsertProductsNoConnectionMapper._();

  static UpsertProductsNoConnectionMapper? _instance;
  static UpsertProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsNoConnectionMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsNoConnection';

  @override
  final MappableFields<UpsertProductsNoConnection> fields = const {};

  static UpsertProductsNoConnection _instantiate(DecodingData data) {
    return UpsertProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsNoConnectionMappable {
  @override
  String toString() {
    return UpsertProductsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsNoConnection,
    );
  }
}

class UpsertProductsTimedOutMapper
    extends ClassMapperBase<UpsertProductsTimedOut> {
  UpsertProductsTimedOutMapper._();

  static UpsertProductsTimedOutMapper? _instance;
  static UpsertProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductsTimedOutMapper._());
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsTimedOut';

  @override
  final MappableFields<UpsertProductsTimedOut> fields = const {};

  static UpsertProductsTimedOut _instantiate(DecodingData data) {
    return UpsertProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsTimedOutMappable {
  @override
  String toString() {
    return UpsertProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsTimedOut,
    );
  }
}

class UpsertProductsTooManyRowsMapper
    extends ClassMapperBase<UpsertProductsTooManyRows> {
  UpsertProductsTooManyRowsMapper._();

  static UpsertProductsTooManyRowsMapper? _instance;
  static UpsertProductsTooManyRowsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsTooManyRowsMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsTooManyRows';

  static int _$count(UpsertProductsTooManyRows v) => v.count;
  static const Field<UpsertProductsTooManyRows, int> _f$count = Field(
    'count',
    _$count,
  );
  static int _$limit(UpsertProductsTooManyRows v) => v.limit;
  static const Field<UpsertProductsTooManyRows, int> _f$limit = Field(
    'limit',
    _$limit,
  );

  @override
  final MappableFields<UpsertProductsTooManyRows> fields = const {
    #count: _f$count,
    #limit: _f$limit,
  };

  static UpsertProductsTooManyRows _instantiate(DecodingData data) {
    return UpsertProductsTooManyRows(data.dec(_f$count), data.dec(_f$limit));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsTooManyRowsMappable {
  @override
  String toString() {
    return UpsertProductsTooManyRowsMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsTooManyRows,
    );
  }
}

class UpsertProductsInvalidValueMapper
    extends ClassMapperBase<UpsertProductsInvalidValue> {
  UpsertProductsInvalidValueMapper._();

  static UpsertProductsInvalidValueMapper? _instance;
  static UpsertProductsInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsInvalidValueMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsInvalidValue';

  static int _$index(UpsertProductsInvalidValue v) => v.index;
  static const Field<UpsertProductsInvalidValue, int> _f$index = Field(
    'index',
    _$index,
  );
  static String _$column(UpsertProductsInvalidValue v) => v.column;
  static const Field<UpsertProductsInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpsertProductsInvalidValue v) => v.problem;
  static const Field<UpsertProductsInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpsertProductsInvalidValue> fields = const {
    #index: _f$index,
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpsertProductsInvalidValue _instantiate(DecodingData data) {
    return UpsertProductsInvalidValue(
      data.dec(_f$index),
      data.dec(_f$column),
      data.dec(_f$problem),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsInvalidValueMappable {
  @override
  String toString() {
    return UpsertProductsInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsInvalidValue,
    );
  }
}

class UpsertProductsUniqueViolationMapper
    extends ClassMapperBase<UpsertProductsUniqueViolation> {
  UpsertProductsUniqueViolationMapper._();

  static UpsertProductsUniqueViolationMapper? _instance;
  static UpsertProductsUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsUniqueViolationMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsUniqueViolation';

  @override
  final MappableFields<UpsertProductsUniqueViolation> fields = const {};

  static UpsertProductsUniqueViolation _instantiate(DecodingData data) {
    return UpsertProductsUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsUniqueViolationMappable {
  @override
  String toString() {
    return UpsertProductsUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as UpsertProductsUniqueViolation);
  }
}

class UpsertProductsAlreadyExistsMapper
    extends ClassMapperBase<UpsertProductsAlreadyExists> {
  UpsertProductsAlreadyExistsMapper._();

  static UpsertProductsAlreadyExistsMapper? _instance;
  static UpsertProductsAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsAlreadyExistsMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsAlreadyExists';

  @override
  final MappableFields<UpsertProductsAlreadyExists> fields = const {};

  static UpsertProductsAlreadyExists _instantiate(DecodingData data) {
    return UpsertProductsAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsAlreadyExistsMappable {
  @override
  String toString() {
    return UpsertProductsAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsAlreadyExists,
    );
  }
}

class UpsertProductsForbiddenMapper
    extends ClassMapperBase<UpsertProductsForbidden> {
  UpsertProductsForbiddenMapper._();

  static UpsertProductsForbiddenMapper? _instance;
  static UpsertProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsForbiddenMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsForbidden';

  @override
  final MappableFields<UpsertProductsForbidden> fields = const {};

  static UpsertProductsForbidden _instantiate(DecodingData data) {
    return UpsertProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsForbiddenMappable {
  @override
  String toString() {
    return UpsertProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsForbidden,
    );
  }
}

class UpsertProductsRejectedMapper
    extends ClassMapperBase<UpsertProductsRejected> {
  UpsertProductsRejectedMapper._();

  static UpsertProductsRejectedMapper? _instance;
  static UpsertProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertProductsRejectedMapper._());
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsRejected';

  static Option<String> _$message(UpsertProductsRejected v) => v.message;
  static const Field<UpsertProductsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpsertProductsRejected> fields = const {
    #message: _f$message,
  };

  static UpsertProductsRejected _instantiate(DecodingData data) {
    return UpsertProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsRejectedMappable {
  @override
  String toString() {
    return UpsertProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsRejected,
    );
  }
}

class UpsertProductsRateLimitedMapper
    extends ClassMapperBase<UpsertProductsRateLimited> {
  UpsertProductsRateLimitedMapper._();

  static UpsertProductsRateLimitedMapper? _instance;
  static UpsertProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsRateLimitedMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsRateLimited';

  @override
  final MappableFields<UpsertProductsRateLimited> fields = const {};

  static UpsertProductsRateLimited _instantiate(DecodingData data) {
    return UpsertProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsRateLimitedMappable {
  @override
  String toString() {
    return UpsertProductsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsRateLimited,
    );
  }
}

class UpsertProductsServerErrorMapper
    extends ClassMapperBase<UpsertProductsServerError> {
  UpsertProductsServerErrorMapper._();

  static UpsertProductsServerErrorMapper? _instance;
  static UpsertProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsServerErrorMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsServerError';

  static int _$statusCode(UpsertProductsServerError v) => v.statusCode;
  static const Field<UpsertProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpsertProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpsertProductsServerError _instantiate(DecodingData data) {
    return UpsertProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsServerErrorMappable {
  @override
  String toString() {
    return UpsertProductsServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsServerError,
    );
  }
}

class UpsertProductsUnexpectedMapper
    extends ClassMapperBase<UpsertProductsUnexpected> {
  UpsertProductsUnexpectedMapper._();

  static UpsertProductsUnexpectedMapper? _instance;
  static UpsertProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertProductsUnexpectedMapper._(),
      );
      UpsertProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertProductsUnexpected';

  static Object _$error(UpsertProductsUnexpected v) => v.error;
  static const Field<UpsertProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpsertProductsUnexpected v) => v.stackTrace;
  static const Field<UpsertProductsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<UpsertProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpsertProductsUnexpected _instantiate(DecodingData data) {
    return UpsertProductsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertProductsUnexpectedMappable {
  @override
  String toString() {
    return UpsertProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpsertProductsUnexpected,
    );
  }
}

