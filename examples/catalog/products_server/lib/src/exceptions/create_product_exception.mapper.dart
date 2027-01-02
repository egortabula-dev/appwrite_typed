// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_product_exception.dart';

class CreateProductExceptionMapper
    extends ClassMapperBase<CreateProductException> {
  CreateProductExceptionMapper._();

  static CreateProductExceptionMapper? _instance;
  static CreateProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductExceptionMapper._());
      CreateProductNoConnectionMapper.ensureInitialized();
      CreateProductTimedOutMapper.ensureInitialized();
      CreateProductInvalidValueMapper.ensureInitialized();
      CreateProductUniqueViolationMapper.ensureInitialized();
      CreateProductAlreadyExistsMapper.ensureInitialized();
      CreateProductForbiddenMapper.ensureInitialized();
      CreateProductRejectedMapper.ensureInitialized();
      CreateProductMalformedRowMapper.ensureInitialized();
      CreateProductRateLimitedMapper.ensureInitialized();
      CreateProductServerErrorMapper.ensureInitialized();
      CreateProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductException';

  @override
  final MappableFields<CreateProductException> fields = const {};

  static CreateProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductExceptionMappable {}

class CreateProductNoConnectionMapper
    extends ClassMapperBase<CreateProductNoConnection> {
  CreateProductNoConnectionMapper._();

  static CreateProductNoConnectionMapper? _instance;
  static CreateProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductNoConnectionMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductNoConnection';

  @override
  final MappableFields<CreateProductNoConnection> fields = const {};

  static CreateProductNoConnection _instantiate(DecodingData data) {
    return CreateProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductNoConnectionMappable {
  @override
  String toString() {
    return CreateProductNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateProductNoConnection,
    );
  }
}

class CreateProductTimedOutMapper
    extends ClassMapperBase<CreateProductTimedOut> {
  CreateProductTimedOutMapper._();

  static CreateProductTimedOutMapper? _instance;
  static CreateProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductTimedOutMapper._());
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductTimedOut';

  @override
  final MappableFields<CreateProductTimedOut> fields = const {};

  static CreateProductTimedOut _instantiate(DecodingData data) {
    return CreateProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductTimedOutMappable {
  @override
  String toString() {
    return CreateProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateProductTimedOut,
    );
  }
}

class CreateProductInvalidValueMapper
    extends ClassMapperBase<CreateProductInvalidValue> {
  CreateProductInvalidValueMapper._();

  static CreateProductInvalidValueMapper? _instance;
  static CreateProductInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductInvalidValueMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductInvalidValue';

  static String _$column(CreateProductInvalidValue v) => v.column;
  static const Field<CreateProductInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateProductInvalidValue v) => v.problem;
  static const Field<CreateProductInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<CreateProductInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateProductInvalidValue _instantiate(DecodingData data) {
    return CreateProductInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductInvalidValueMappable {
  @override
  String toString() {
    return CreateProductInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateProductInvalidValue,
    );
  }
}

class CreateProductUniqueViolationMapper
    extends ClassMapperBase<CreateProductUniqueViolation> {
  CreateProductUniqueViolationMapper._();

  static CreateProductUniqueViolationMapper? _instance;
  static CreateProductUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductUniqueViolationMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductUniqueViolation';

  @override
  final MappableFields<CreateProductUniqueViolation> fields = const {};

  static CreateProductUniqueViolation _instantiate(DecodingData data) {
    return CreateProductUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductUniqueViolationMappable {
  @override
  String toString() {
    return CreateProductUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as CreateProductUniqueViolation);
  }
}

class CreateProductAlreadyExistsMapper
    extends ClassMapperBase<CreateProductAlreadyExists> {
  CreateProductAlreadyExistsMapper._();

  static CreateProductAlreadyExistsMapper? _instance;
  static CreateProductAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductAlreadyExistsMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductAlreadyExists';

  @override
  final MappableFields<CreateProductAlreadyExists> fields = const {};

  static CreateProductAlreadyExists _instantiate(DecodingData data) {
    return CreateProductAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductAlreadyExistsMappable {
  @override
  String toString() {
    return CreateProductAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateProductAlreadyExists,
    );
  }
}

class CreateProductForbiddenMapper
    extends ClassMapperBase<CreateProductForbidden> {
  CreateProductForbiddenMapper._();

  static CreateProductForbiddenMapper? _instance;
  static CreateProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductForbiddenMapper._());
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductForbidden';

  @override
  final MappableFields<CreateProductForbidden> fields = const {};

  static CreateProductForbidden _instantiate(DecodingData data) {
    return CreateProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductForbiddenMappable {
  @override
  String toString() {
    return CreateProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateProductForbidden,
    );
  }
}

class CreateProductRejectedMapper
    extends ClassMapperBase<CreateProductRejected> {
  CreateProductRejectedMapper._();

  static CreateProductRejectedMapper? _instance;
  static CreateProductRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateProductRejectedMapper._());
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductRejected';

  static Option<String> _$message(CreateProductRejected v) => v.message;
  static const Field<CreateProductRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateProductRejected> fields = const {
    #message: _f$message,
  };

  static CreateProductRejected _instantiate(DecodingData data) {
    return CreateProductRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductRejectedMappable {
  @override
  String toString() {
    return CreateProductRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateProductRejected,
    );
  }
}

class CreateProductMalformedRowMapper
    extends ClassMapperBase<CreateProductMalformedRow> {
  CreateProductMalformedRowMapper._();

  static CreateProductMalformedRowMapper? _instance;
  static CreateProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductMalformedRowMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductMalformedRow';

  static MappingFailure _$failure(CreateProductMalformedRow v) => v.failure;
  static const Field<CreateProductMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<CreateProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateProductMalformedRow _instantiate(DecodingData data) {
    return CreateProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductMalformedRowMappable {
  @override
  String toString() {
    return CreateProductMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateProductMalformedRow,
    );
  }
}

class CreateProductRateLimitedMapper
    extends ClassMapperBase<CreateProductRateLimited> {
  CreateProductRateLimitedMapper._();

  static CreateProductRateLimitedMapper? _instance;
  static CreateProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductRateLimitedMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductRateLimited';

  @override
  final MappableFields<CreateProductRateLimited> fields = const {};

  static CreateProductRateLimited _instantiate(DecodingData data) {
    return CreateProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductRateLimitedMappable {
  @override
  String toString() {
    return CreateProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateProductRateLimited,
    );
  }
}

class CreateProductServerErrorMapper
    extends ClassMapperBase<CreateProductServerError> {
  CreateProductServerErrorMapper._();

  static CreateProductServerErrorMapper? _instance;
  static CreateProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductServerErrorMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductServerError';

  static int _$statusCode(CreateProductServerError v) => v.statusCode;
  static const Field<CreateProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateProductServerError _instantiate(DecodingData data) {
    return CreateProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductServerErrorMappable {
  @override
  String toString() {
    return CreateProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateProductServerError,
    );
  }
}

class CreateProductUnexpectedMapper
    extends ClassMapperBase<CreateProductUnexpected> {
  CreateProductUnexpectedMapper._();

  static CreateProductUnexpectedMapper? _instance;
  static CreateProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateProductUnexpectedMapper._(),
      );
      CreateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateProductUnexpected';

  static Object _$error(CreateProductUnexpected v) => v.error;
  static const Field<CreateProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateProductUnexpected v) => v.stackTrace;
  static const Field<CreateProductUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateProductUnexpected _instantiate(DecodingData data) {
    return CreateProductUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateProductUnexpectedMappable {
  @override
  String toString() {
    return CreateProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateProductUnexpected,
    );
  }
}

