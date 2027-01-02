// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_or_create_order_exception.dart';

class GetOrCreateOrderExceptionMapper
    extends ClassMapperBase<GetOrCreateOrderException> {
  GetOrCreateOrderExceptionMapper._();

  static GetOrCreateOrderExceptionMapper? _instance;
  static GetOrCreateOrderExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderExceptionMapper._(),
      );
      GetOrCreateOrderNoConnectionMapper.ensureInitialized();
      GetOrCreateOrderTimedOutMapper.ensureInitialized();
      GetOrCreateOrderInvalidValueMapper.ensureInitialized();
      GetOrCreateOrderUniqueViolationMapper.ensureInitialized();
      GetOrCreateOrderAlreadyExistsMapper.ensureInitialized();
      GetOrCreateOrderForbiddenMapper.ensureInitialized();
      GetOrCreateOrderRejectedMapper.ensureInitialized();
      GetOrCreateOrderMalformedRowMapper.ensureInitialized();
      GetOrCreateOrderRateLimitedMapper.ensureInitialized();
      GetOrCreateOrderServerErrorMapper.ensureInitialized();
      GetOrCreateOrderUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderException';

  @override
  final MappableFields<GetOrCreateOrderException> fields = const {};

  static GetOrCreateOrderException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetOrCreateOrderException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderExceptionMappable {}

class GetOrCreateOrderNoConnectionMapper
    extends ClassMapperBase<GetOrCreateOrderNoConnection> {
  GetOrCreateOrderNoConnectionMapper._();

  static GetOrCreateOrderNoConnectionMapper? _instance;
  static GetOrCreateOrderNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderNoConnectionMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderNoConnection';

  @override
  final MappableFields<GetOrCreateOrderNoConnection> fields = const {};

  static GetOrCreateOrderNoConnection _instantiate(DecodingData data) {
    return GetOrCreateOrderNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderNoConnectionMappable {
  @override
  String toString() {
    return GetOrCreateOrderNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as GetOrCreateOrderNoConnection);
  }
}

class GetOrCreateOrderTimedOutMapper
    extends ClassMapperBase<GetOrCreateOrderTimedOut> {
  GetOrCreateOrderTimedOutMapper._();

  static GetOrCreateOrderTimedOutMapper? _instance;
  static GetOrCreateOrderTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderTimedOutMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderTimedOut';

  @override
  final MappableFields<GetOrCreateOrderTimedOut> fields = const {};

  static GetOrCreateOrderTimedOut _instantiate(DecodingData data) {
    return GetOrCreateOrderTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderTimedOutMappable {
  @override
  String toString() {
    return GetOrCreateOrderTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderTimedOut,
    );
  }
}

class GetOrCreateOrderInvalidValueMapper
    extends ClassMapperBase<GetOrCreateOrderInvalidValue> {
  GetOrCreateOrderInvalidValueMapper._();

  static GetOrCreateOrderInvalidValueMapper? _instance;
  static GetOrCreateOrderInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderInvalidValueMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderInvalidValue';

  static String _$column(GetOrCreateOrderInvalidValue v) => v.column;
  static const Field<GetOrCreateOrderInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(GetOrCreateOrderInvalidValue v) => v.problem;
  static const Field<GetOrCreateOrderInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<GetOrCreateOrderInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static GetOrCreateOrderInvalidValue _instantiate(DecodingData data) {
    return GetOrCreateOrderInvalidValue(
      data.dec(_f$column),
      data.dec(_f$problem),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderInvalidValueMappable {
  @override
  String toString() {
    return GetOrCreateOrderInvalidValueMapper.ensureInitialized()
        .stringifyValue(this as GetOrCreateOrderInvalidValue);
  }
}

class GetOrCreateOrderUniqueViolationMapper
    extends ClassMapperBase<GetOrCreateOrderUniqueViolation> {
  GetOrCreateOrderUniqueViolationMapper._();

  static GetOrCreateOrderUniqueViolationMapper? _instance;
  static GetOrCreateOrderUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderUniqueViolationMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderUniqueViolation';

  @override
  final MappableFields<GetOrCreateOrderUniqueViolation> fields = const {};

  static GetOrCreateOrderUniqueViolation _instantiate(DecodingData data) {
    return GetOrCreateOrderUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderUniqueViolationMappable {
  @override
  String toString() {
    return GetOrCreateOrderUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as GetOrCreateOrderUniqueViolation);
  }
}

class GetOrCreateOrderAlreadyExistsMapper
    extends ClassMapperBase<GetOrCreateOrderAlreadyExists> {
  GetOrCreateOrderAlreadyExistsMapper._();

  static GetOrCreateOrderAlreadyExistsMapper? _instance;
  static GetOrCreateOrderAlreadyExistsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderAlreadyExistsMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderAlreadyExists';

  @override
  final MappableFields<GetOrCreateOrderAlreadyExists> fields = const {};

  static GetOrCreateOrderAlreadyExists _instantiate(DecodingData data) {
    return GetOrCreateOrderAlreadyExists();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderAlreadyExistsMappable {
  @override
  String toString() {
    return GetOrCreateOrderAlreadyExistsMapper.ensureInitialized()
        .stringifyValue(this as GetOrCreateOrderAlreadyExists);
  }
}

class GetOrCreateOrderForbiddenMapper
    extends ClassMapperBase<GetOrCreateOrderForbidden> {
  GetOrCreateOrderForbiddenMapper._();

  static GetOrCreateOrderForbiddenMapper? _instance;
  static GetOrCreateOrderForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderForbiddenMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderForbidden';

  @override
  final MappableFields<GetOrCreateOrderForbidden> fields = const {};

  static GetOrCreateOrderForbidden _instantiate(DecodingData data) {
    return GetOrCreateOrderForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderForbiddenMappable {
  @override
  String toString() {
    return GetOrCreateOrderForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderForbidden,
    );
  }
}

class GetOrCreateOrderRejectedMapper
    extends ClassMapperBase<GetOrCreateOrderRejected> {
  GetOrCreateOrderRejectedMapper._();

  static GetOrCreateOrderRejectedMapper? _instance;
  static GetOrCreateOrderRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderRejectedMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderRejected';

  static Option<String> _$message(GetOrCreateOrderRejected v) => v.message;
  static const Field<GetOrCreateOrderRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<GetOrCreateOrderRejected> fields = const {
    #message: _f$message,
  };

  static GetOrCreateOrderRejected _instantiate(DecodingData data) {
    return GetOrCreateOrderRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderRejectedMappable {
  @override
  String toString() {
    return GetOrCreateOrderRejectedMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderRejected,
    );
  }
}

class GetOrCreateOrderMalformedRowMapper
    extends ClassMapperBase<GetOrCreateOrderMalformedRow> {
  GetOrCreateOrderMalformedRowMapper._();

  static GetOrCreateOrderMalformedRowMapper? _instance;
  static GetOrCreateOrderMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderMalformedRowMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderMalformedRow';

  static MappingFailure _$failure(GetOrCreateOrderMalformedRow v) => v.failure;
  static const Field<GetOrCreateOrderMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<GetOrCreateOrderMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetOrCreateOrderMalformedRow _instantiate(DecodingData data) {
    return GetOrCreateOrderMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderMalformedRowMappable {
  @override
  String toString() {
    return GetOrCreateOrderMalformedRowMapper.ensureInitialized()
        .stringifyValue(this as GetOrCreateOrderMalformedRow);
  }
}

class GetOrCreateOrderRateLimitedMapper
    extends ClassMapperBase<GetOrCreateOrderRateLimited> {
  GetOrCreateOrderRateLimitedMapper._();

  static GetOrCreateOrderRateLimitedMapper? _instance;
  static GetOrCreateOrderRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderRateLimitedMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderRateLimited';

  @override
  final MappableFields<GetOrCreateOrderRateLimited> fields = const {};

  static GetOrCreateOrderRateLimited _instantiate(DecodingData data) {
    return GetOrCreateOrderRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderRateLimitedMappable {
  @override
  String toString() {
    return GetOrCreateOrderRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderRateLimited,
    );
  }
}

class GetOrCreateOrderServerErrorMapper
    extends ClassMapperBase<GetOrCreateOrderServerError> {
  GetOrCreateOrderServerErrorMapper._();

  static GetOrCreateOrderServerErrorMapper? _instance;
  static GetOrCreateOrderServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderServerErrorMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderServerError';

  static int _$statusCode(GetOrCreateOrderServerError v) => v.statusCode;
  static const Field<GetOrCreateOrderServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetOrCreateOrderServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetOrCreateOrderServerError _instantiate(DecodingData data) {
    return GetOrCreateOrderServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderServerErrorMappable {
  @override
  String toString() {
    return GetOrCreateOrderServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderServerError,
    );
  }
}

class GetOrCreateOrderUnexpectedMapper
    extends ClassMapperBase<GetOrCreateOrderUnexpected> {
  GetOrCreateOrderUnexpectedMapper._();

  static GetOrCreateOrderUnexpectedMapper? _instance;
  static GetOrCreateOrderUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrCreateOrderUnexpectedMapper._(),
      );
      GetOrCreateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrCreateOrderUnexpected';

  static Object _$error(GetOrCreateOrderUnexpected v) => v.error;
  static const Field<GetOrCreateOrderUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetOrCreateOrderUnexpected v) => v.stackTrace;
  static const Field<GetOrCreateOrderUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<GetOrCreateOrderUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetOrCreateOrderUnexpected _instantiate(DecodingData data) {
    return GetOrCreateOrderUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrCreateOrderUnexpectedMappable {
  @override
  String toString() {
    return GetOrCreateOrderUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetOrCreateOrderUnexpected,
    );
  }
}

