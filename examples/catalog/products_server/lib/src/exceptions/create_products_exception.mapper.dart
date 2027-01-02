// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_products_exception.dart';

class CreateProductsExceptionMapper
    extends ClassMapperBase<CreateProductsException> {
  CreateProductsExceptionMapper._();

  static CreateProductsExceptionMapper? _instance;
  static CreateProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsExceptionMapper._(),
      );
      CreateProductsNoConnectionMapper.ensureInitialized();
      CreateProductsTimedOutMapper.ensureInitialized();
      CreateProductsTooManyRowsMapper.ensureInitialized();
      CreateProductsInvalidValueMapper.ensureInitialized();
      CreateProductsUniqueViolationMapper.ensureInitialized();
      CreateProductsAlreadyExistsMapper.ensureInitialized();
      CreateProductsForbiddenMapper.ensureInitialized();
      CreateProductsRejectedMapper.ensureInitialized();
      CreateProductsRateLimitedMapper.ensureInitialized();
      CreateProductsServerErrorMapper.ensureInitialized();
      CreateProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsException';

  @override
  final MappableFields<CreateProductsException> fields = const {};

  static CreateProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsExceptionMappable {}

class CreateProductsNoConnectionMapper
    extends ClassMapperBase<CreateProductsNoConnection> {
  CreateProductsNoConnectionMapper._();

  static CreateProductsNoConnectionMapper? _instance;
  static CreateProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsNoConnectionMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsNoConnection';

  @override
  final MappableFields<CreateProductsNoConnection> fields = const {};

  static CreateProductsNoConnection _instantiate(DecodingData data) {
    return CreateProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsNoConnectionMappable {
  @override
  String toString() {
    return CreateProductsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateProductsNoConnection,
    );
  }
}

class CreateProductsTimedOutMapper
    extends ClassMapperBase<CreateProductsTimedOut> {
  CreateProductsTimedOutMapper._();

  static CreateProductsTimedOutMapper? _instance;
  static CreateProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductsTimedOutMapper._());
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsTimedOut';

  @override
  final MappableFields<CreateProductsTimedOut> fields = const {};

  static CreateProductsTimedOut _instantiate(DecodingData data) {
    return CreateProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsTimedOutMappable {
  @override
  String toString() {
    return CreateProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateProductsTimedOut,
    );
  }
}

class CreateProductsTooManyRowsMapper
    extends ClassMapperBase<CreateProductsTooManyRows> {
  CreateProductsTooManyRowsMapper._();

  static CreateProductsTooManyRowsMapper? _instance;
  static CreateProductsTooManyRowsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsTooManyRowsMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsTooManyRows';

  static int _$count(CreateProductsTooManyRows v) => v.count;
  static const Field<CreateProductsTooManyRows, int> _f$count = Field(
    'count',
    _$count,
  );
  static int _$limit(CreateProductsTooManyRows v) => v.limit;
  static const Field<CreateProductsTooManyRows, int> _f$limit = Field(
    'limit',
    _$limit,
  );

  @override
  final MappableFields<CreateProductsTooManyRows> fields = const {
    #count: _f$count,
    #limit: _f$limit,
  };

  static CreateProductsTooManyRows _instantiate(DecodingData data) {
    return CreateProductsTooManyRows(data.dec(_f$count), data.dec(_f$limit));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsTooManyRowsMappable {
  @override
  String toString() {
    return CreateProductsTooManyRowsMapper.ensureInitialized().stringifyValue(
      this as CreateProductsTooManyRows,
    );
  }
}

class CreateProductsInvalidValueMapper
    extends ClassMapperBase<CreateProductsInvalidValue> {
  CreateProductsInvalidValueMapper._();

  static CreateProductsInvalidValueMapper? _instance;
  static CreateProductsInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsInvalidValueMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsInvalidValue';

  static int _$index(CreateProductsInvalidValue v) => v.index;
  static const Field<CreateProductsInvalidValue, int> _f$index = Field(
    'index',
    _$index,
  );
  static String _$column(CreateProductsInvalidValue v) => v.column;
  static const Field<CreateProductsInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateProductsInvalidValue v) => v.problem;
  static const Field<CreateProductsInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<CreateProductsInvalidValue> fields = const {
    #index: _f$index,
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateProductsInvalidValue _instantiate(DecodingData data) {
    return CreateProductsInvalidValue(
      data.dec(_f$index),
      data.dec(_f$column),
      data.dec(_f$problem),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsInvalidValueMappable {
  @override
  String toString() {
    return CreateProductsInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateProductsInvalidValue,
    );
  }
}

class CreateProductsUniqueViolationMapper
    extends ClassMapperBase<CreateProductsUniqueViolation> {
  CreateProductsUniqueViolationMapper._();

  static CreateProductsUniqueViolationMapper? _instance;
  static CreateProductsUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsUniqueViolationMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsUniqueViolation';

  @override
  final MappableFields<CreateProductsUniqueViolation> fields = const {};

  static CreateProductsUniqueViolation _instantiate(DecodingData data) {
    return CreateProductsUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsUniqueViolationMappable {
  @override
  String toString() {
    return CreateProductsUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as CreateProductsUniqueViolation);
  }
}

class CreateProductsAlreadyExistsMapper
    extends ClassMapperBase<CreateProductsAlreadyExists> {
  CreateProductsAlreadyExistsMapper._();

  static CreateProductsAlreadyExistsMapper? _instance;
  static CreateProductsAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsAlreadyExistsMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsAlreadyExists';

  @override
  final MappableFields<CreateProductsAlreadyExists> fields = const {};

  static CreateProductsAlreadyExists _instantiate(DecodingData data) {
    return CreateProductsAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsAlreadyExistsMappable {
  @override
  String toString() {
    return CreateProductsAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateProductsAlreadyExists,
    );
  }
}

class CreateProductsForbiddenMapper
    extends ClassMapperBase<CreateProductsForbidden> {
  CreateProductsForbiddenMapper._();

  static CreateProductsForbiddenMapper? _instance;
  static CreateProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsForbiddenMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsForbidden';

  @override
  final MappableFields<CreateProductsForbidden> fields = const {};

  static CreateProductsForbidden _instantiate(DecodingData data) {
    return CreateProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsForbiddenMappable {
  @override
  String toString() {
    return CreateProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateProductsForbidden,
    );
  }
}

class CreateProductsRejectedMapper
    extends ClassMapperBase<CreateProductsRejected> {
  CreateProductsRejectedMapper._();

  static CreateProductsRejectedMapper? _instance;
  static CreateProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductsRejectedMapper._());
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsRejected';

  static Option<String> _$message(CreateProductsRejected v) => v.message;
  static const Field<CreateProductsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateProductsRejected> fields = const {
    #message: _f$message,
  };

  static CreateProductsRejected _instantiate(DecodingData data) {
    return CreateProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsRejectedMappable {
  @override
  String toString() {
    return CreateProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateProductsRejected,
    );
  }
}

class CreateProductsRateLimitedMapper
    extends ClassMapperBase<CreateProductsRateLimited> {
  CreateProductsRateLimitedMapper._();

  static CreateProductsRateLimitedMapper? _instance;
  static CreateProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsRateLimitedMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsRateLimited';

  @override
  final MappableFields<CreateProductsRateLimited> fields = const {};

  static CreateProductsRateLimited _instantiate(DecodingData data) {
    return CreateProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsRateLimitedMappable {
  @override
  String toString() {
    return CreateProductsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateProductsRateLimited,
    );
  }
}

class CreateProductsServerErrorMapper
    extends ClassMapperBase<CreateProductsServerError> {
  CreateProductsServerErrorMapper._();

  static CreateProductsServerErrorMapper? _instance;
  static CreateProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsServerErrorMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsServerError';

  static int _$statusCode(CreateProductsServerError v) => v.statusCode;
  static const Field<CreateProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateProductsServerError _instantiate(DecodingData data) {
    return CreateProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsServerErrorMappable {
  @override
  String toString() {
    return CreateProductsServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateProductsServerError,
    );
  }
}

class CreateProductsUnexpectedMapper
    extends ClassMapperBase<CreateProductsUnexpected> {
  CreateProductsUnexpectedMapper._();

  static CreateProductsUnexpectedMapper? _instance;
  static CreateProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductsUnexpectedMapper._(),
      );
      CreateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductsUnexpected';

  static Object _$error(CreateProductsUnexpected v) => v.error;
  static const Field<CreateProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateProductsUnexpected v) => v.stackTrace;
  static const Field<CreateProductsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<CreateProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateProductsUnexpected _instantiate(DecodingData data) {
    return CreateProductsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductsUnexpectedMappable {
  @override
  String toString() {
    return CreateProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateProductsUnexpected,
    );
  }
}

