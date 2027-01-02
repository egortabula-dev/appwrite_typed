// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'create_order_exception.dart';

class CreateOrderExceptionMapper extends ClassMapperBase<CreateOrderException> {
  CreateOrderExceptionMapper._();

  static CreateOrderExceptionMapper? _instance;
  static CreateOrderExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderExceptionMapper._());
      CreateOrderNoConnectionMapper.ensureInitialized();
      CreateOrderTimedOutMapper.ensureInitialized();
      CreateOrderInvalidValueMapper.ensureInitialized();
      CreateOrderUniqueViolationMapper.ensureInitialized();
      CreateOrderAlreadyExistsMapper.ensureInitialized();
      CreateOrderForbiddenMapper.ensureInitialized();
      CreateOrderRejectedMapper.ensureInitialized();
      CreateOrderMalformedRowMapper.ensureInitialized();
      CreateOrderRateLimitedMapper.ensureInitialized();
      CreateOrderServerErrorMapper.ensureInitialized();
      CreateOrderUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderException';

  @override
  final MappableFields<CreateOrderException> fields = const {};

  static CreateOrderException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('CreateOrderException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderExceptionMappable {}

class CreateOrderNoConnectionMapper
    extends ClassMapperBase<CreateOrderNoConnection> {
  CreateOrderNoConnectionMapper._();

  static CreateOrderNoConnectionMapper? _instance;
  static CreateOrderNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateOrderNoConnectionMapper._(),
      );
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderNoConnection';

  @override
  final MappableFields<CreateOrderNoConnection> fields = const {};

  static CreateOrderNoConnection _instantiate(DecodingData data) {
    return CreateOrderNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderNoConnectionMappable {
  @override
  String toString() {
    return CreateOrderNoConnectionMapper.ensureInitialized().stringifyValue(
      this as CreateOrderNoConnection,
    );
  }
}

class CreateOrderTimedOutMapper extends ClassMapperBase<CreateOrderTimedOut> {
  CreateOrderTimedOutMapper._();

  static CreateOrderTimedOutMapper? _instance;
  static CreateOrderTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderTimedOutMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderTimedOut';

  @override
  final MappableFields<CreateOrderTimedOut> fields = const {};

  static CreateOrderTimedOut _instantiate(DecodingData data) {
    return CreateOrderTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderTimedOutMappable {
  @override
  String toString() {
    return CreateOrderTimedOutMapper.ensureInitialized().stringifyValue(
      this as CreateOrderTimedOut,
    );
  }
}

class CreateOrderInvalidValueMapper
    extends ClassMapperBase<CreateOrderInvalidValue> {
  CreateOrderInvalidValueMapper._();

  static CreateOrderInvalidValueMapper? _instance;
  static CreateOrderInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateOrderInvalidValueMapper._(),
      );
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderInvalidValue';

  static String _$column(CreateOrderInvalidValue v) => v.column;
  static const Field<CreateOrderInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(CreateOrderInvalidValue v) => v.problem;
  static const Field<CreateOrderInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<CreateOrderInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static CreateOrderInvalidValue _instantiate(DecodingData data) {
    return CreateOrderInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderInvalidValueMappable {
  @override
  String toString() {
    return CreateOrderInvalidValueMapper.ensureInitialized().stringifyValue(
      this as CreateOrderInvalidValue,
    );
  }
}

class CreateOrderUniqueViolationMapper
    extends ClassMapperBase<CreateOrderUniqueViolation> {
  CreateOrderUniqueViolationMapper._();

  static CreateOrderUniqueViolationMapper? _instance;
  static CreateOrderUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateOrderUniqueViolationMapper._(),
      );
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderUniqueViolation';

  @override
  final MappableFields<CreateOrderUniqueViolation> fields = const {};

  static CreateOrderUniqueViolation _instantiate(DecodingData data) {
    return CreateOrderUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderUniqueViolationMappable {
  @override
  String toString() {
    return CreateOrderUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as CreateOrderUniqueViolation,
    );
  }
}

class CreateOrderAlreadyExistsMapper
    extends ClassMapperBase<CreateOrderAlreadyExists> {
  CreateOrderAlreadyExistsMapper._();

  static CreateOrderAlreadyExistsMapper? _instance;
  static CreateOrderAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateOrderAlreadyExistsMapper._(),
      );
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderAlreadyExists';

  @override
  final MappableFields<CreateOrderAlreadyExists> fields = const {};

  static CreateOrderAlreadyExists _instantiate(DecodingData data) {
    return CreateOrderAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderAlreadyExistsMappable {
  @override
  String toString() {
    return CreateOrderAlreadyExistsMapper.ensureInitialized().stringifyValue(
      this as CreateOrderAlreadyExists,
    );
  }
}

class CreateOrderForbiddenMapper extends ClassMapperBase<CreateOrderForbidden> {
  CreateOrderForbiddenMapper._();

  static CreateOrderForbiddenMapper? _instance;
  static CreateOrderForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderForbiddenMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderForbidden';

  @override
  final MappableFields<CreateOrderForbidden> fields = const {};

  static CreateOrderForbidden _instantiate(DecodingData data) {
    return CreateOrderForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderForbiddenMappable {
  @override
  String toString() {
    return CreateOrderForbiddenMapper.ensureInitialized().stringifyValue(
      this as CreateOrderForbidden,
    );
  }
}

class CreateOrderRejectedMapper extends ClassMapperBase<CreateOrderRejected> {
  CreateOrderRejectedMapper._();

  static CreateOrderRejectedMapper? _instance;
  static CreateOrderRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderRejectedMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderRejected';

  static Option<String> _$message(CreateOrderRejected v) => v.message;
  static const Field<CreateOrderRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<CreateOrderRejected> fields = const {
    #message: _f$message,
  };

  static CreateOrderRejected _instantiate(DecodingData data) {
    return CreateOrderRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderRejectedMappable {
  @override
  String toString() {
    return CreateOrderRejectedMapper.ensureInitialized().stringifyValue(
      this as CreateOrderRejected,
    );
  }
}

class CreateOrderMalformedRowMapper
    extends ClassMapperBase<CreateOrderMalformedRow> {
  CreateOrderMalformedRowMapper._();

  static CreateOrderMalformedRowMapper? _instance;
  static CreateOrderMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CreateOrderMalformedRowMapper._(),
      );
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderMalformedRow';

  static MappingFailure _$failure(CreateOrderMalformedRow v) => v.failure;
  static const Field<CreateOrderMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<CreateOrderMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static CreateOrderMalformedRow _instantiate(DecodingData data) {
    return CreateOrderMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderMalformedRowMappable {
  @override
  String toString() {
    return CreateOrderMalformedRowMapper.ensureInitialized().stringifyValue(
      this as CreateOrderMalformedRow,
    );
  }
}

class CreateOrderRateLimitedMapper
    extends ClassMapperBase<CreateOrderRateLimited> {
  CreateOrderRateLimitedMapper._();

  static CreateOrderRateLimitedMapper? _instance;
  static CreateOrderRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderRateLimitedMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderRateLimited';

  @override
  final MappableFields<CreateOrderRateLimited> fields = const {};

  static CreateOrderRateLimited _instantiate(DecodingData data) {
    return CreateOrderRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderRateLimitedMappable {
  @override
  String toString() {
    return CreateOrderRateLimitedMapper.ensureInitialized().stringifyValue(
      this as CreateOrderRateLimited,
    );
  }
}

class CreateOrderServerErrorMapper
    extends ClassMapperBase<CreateOrderServerError> {
  CreateOrderServerErrorMapper._();

  static CreateOrderServerErrorMapper? _instance;
  static CreateOrderServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderServerErrorMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderServerError';

  static int _$statusCode(CreateOrderServerError v) => v.statusCode;
  static const Field<CreateOrderServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<CreateOrderServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static CreateOrderServerError _instantiate(DecodingData data) {
    return CreateOrderServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderServerErrorMappable {
  @override
  String toString() {
    return CreateOrderServerErrorMapper.ensureInitialized().stringifyValue(
      this as CreateOrderServerError,
    );
  }
}

class CreateOrderUnexpectedMapper
    extends ClassMapperBase<CreateOrderUnexpected> {
  CreateOrderUnexpectedMapper._();

  static CreateOrderUnexpectedMapper? _instance;
  static CreateOrderUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CreateOrderUnexpectedMapper._());
      CreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CreateOrderUnexpected';

  static Object _$error(CreateOrderUnexpected v) => v.error;
  static const Field<CreateOrderUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(CreateOrderUnexpected v) => v.stackTrace;
  static const Field<CreateOrderUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<CreateOrderUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static CreateOrderUnexpected _instantiate(DecodingData data) {
    return CreateOrderUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CreateOrderUnexpectedMappable {
  @override
  String toString() {
    return CreateOrderUnexpectedMapper.ensureInitialized().stringifyValue(
      this as CreateOrderUnexpected,
    );
  }
}

