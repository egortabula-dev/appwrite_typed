// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_order_exception.dart';

class GetOrderExceptionMapper extends ClassMapperBase<GetOrderException> {
  GetOrderExceptionMapper._();

  static GetOrderExceptionMapper? _instance;
  static GetOrderExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderExceptionMapper._());
      GetOrderNoConnectionMapper.ensureInitialized();
      GetOrderTimedOutMapper.ensureInitialized();
      GetOrderNotFoundMapper.ensureInitialized();
      GetOrderForbiddenMapper.ensureInitialized();
      GetOrderMalformedRowMapper.ensureInitialized();
      GetOrderRateLimitedMapper.ensureInitialized();
      GetOrderServerErrorMapper.ensureInitialized();
      GetOrderUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderException';

  @override
  final MappableFields<GetOrderException> fields = const {};

  static GetOrderException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetOrderException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderExceptionMappable {}

class GetOrderNoConnectionMapper extends ClassMapperBase<GetOrderNoConnection> {
  GetOrderNoConnectionMapper._();

  static GetOrderNoConnectionMapper? _instance;
  static GetOrderNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderNoConnectionMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderNoConnection';

  @override
  final MappableFields<GetOrderNoConnection> fields = const {};

  static GetOrderNoConnection _instantiate(DecodingData data) {
    return GetOrderNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderNoConnectionMappable {
  @override
  String toString() {
    return GetOrderNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetOrderNoConnection,
    );
  }
}

class GetOrderTimedOutMapper extends ClassMapperBase<GetOrderTimedOut> {
  GetOrderTimedOutMapper._();

  static GetOrderTimedOutMapper? _instance;
  static GetOrderTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderTimedOutMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderTimedOut';

  @override
  final MappableFields<GetOrderTimedOut> fields = const {};

  static GetOrderTimedOut _instantiate(DecodingData data) {
    return GetOrderTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderTimedOutMappable {
  @override
  String toString() {
    return GetOrderTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetOrderTimedOut,
    );
  }
}

class GetOrderNotFoundMapper extends ClassMapperBase<GetOrderNotFound> {
  GetOrderNotFoundMapper._();

  static GetOrderNotFoundMapper? _instance;
  static GetOrderNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderNotFoundMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderNotFound';

  @override
  final MappableFields<GetOrderNotFound> fields = const {};

  static GetOrderNotFound _instantiate(DecodingData data) {
    return GetOrderNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderNotFoundMappable {
  @override
  String toString() {
    return GetOrderNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetOrderNotFound,
    );
  }
}

class GetOrderForbiddenMapper extends ClassMapperBase<GetOrderForbidden> {
  GetOrderForbiddenMapper._();

  static GetOrderForbiddenMapper? _instance;
  static GetOrderForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderForbiddenMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderForbidden';

  @override
  final MappableFields<GetOrderForbidden> fields = const {};

  static GetOrderForbidden _instantiate(DecodingData data) {
    return GetOrderForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderForbiddenMappable {
  @override
  String toString() {
    return GetOrderForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetOrderForbidden,
    );
  }
}

class GetOrderMalformedRowMapper extends ClassMapperBase<GetOrderMalformedRow> {
  GetOrderMalformedRowMapper._();

  static GetOrderMalformedRowMapper? _instance;
  static GetOrderMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderMalformedRowMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderMalformedRow';

  static MappingFailure _$failure(GetOrderMalformedRow v) => v.failure;
  static const Field<GetOrderMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetOrderMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetOrderMalformedRow _instantiate(DecodingData data) {
    return GetOrderMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderMalformedRowMappable {
  @override
  String toString() {
    return GetOrderMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetOrderMalformedRow,
    );
  }
}

class GetOrderRateLimitedMapper extends ClassMapperBase<GetOrderRateLimited> {
  GetOrderRateLimitedMapper._();

  static GetOrderRateLimitedMapper? _instance;
  static GetOrderRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderRateLimitedMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderRateLimited';

  @override
  final MappableFields<GetOrderRateLimited> fields = const {};

  static GetOrderRateLimited _instantiate(DecodingData data) {
    return GetOrderRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderRateLimitedMappable {
  @override
  String toString() {
    return GetOrderRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetOrderRateLimited,
    );
  }
}

class GetOrderServerErrorMapper extends ClassMapperBase<GetOrderServerError> {
  GetOrderServerErrorMapper._();

  static GetOrderServerErrorMapper? _instance;
  static GetOrderServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderServerErrorMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderServerError';

  static int _$statusCode(GetOrderServerError v) => v.statusCode;
  static const Field<GetOrderServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetOrderServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetOrderServerError _instantiate(DecodingData data) {
    return GetOrderServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderServerErrorMappable {
  @override
  String toString() {
    return GetOrderServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetOrderServerError,
    );
  }
}

class GetOrderUnexpectedMapper extends ClassMapperBase<GetOrderUnexpected> {
  GetOrderUnexpectedMapper._();

  static GetOrderUnexpectedMapper? _instance;
  static GetOrderUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrderUnexpectedMapper._());
      GetOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrderUnexpected';

  static Object _$error(GetOrderUnexpected v) => v.error;
  static const Field<GetOrderUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetOrderUnexpected v) => v.stackTrace;
  static const Field<GetOrderUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetOrderUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetOrderUnexpected _instantiate(DecodingData data) {
    return GetOrderUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrderUnexpectedMappable {
  @override
  String toString() {
    return GetOrderUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetOrderUnexpected,
    );
  }
}

