// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_orders_exception.dart';

class GetOrdersExceptionMapper extends ClassMapperBase<GetOrdersException> {
  GetOrdersExceptionMapper._();

  static GetOrdersExceptionMapper? _instance;
  static GetOrdersExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersExceptionMapper._());
      GetOrdersNoConnectionMapper.ensureInitialized();
      GetOrdersTimedOutMapper.ensureInitialized();
      GetOrdersForbiddenMapper.ensureInitialized();
      GetOrdersCursorNotFoundMapper.ensureInitialized();
      GetOrdersRejectedMapper.ensureInitialized();
      GetOrdersMalformedRowMapper.ensureInitialized();
      GetOrdersRateLimitedMapper.ensureInitialized();
      GetOrdersServerErrorMapper.ensureInitialized();
      GetOrdersUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersException';

  @override
  final MappableFields<GetOrdersException> fields = const {};

  static GetOrdersException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetOrdersException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersExceptionMappable {}

class GetOrdersNoConnectionMapper
    extends ClassMapperBase<GetOrdersNoConnection> {
  GetOrdersNoConnectionMapper._();

  static GetOrdersNoConnectionMapper? _instance;
  static GetOrdersNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersNoConnectionMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersNoConnection';

  @override
  final MappableFields<GetOrdersNoConnection> fields = const {};

  static GetOrdersNoConnection _instantiate(DecodingData data) {
    return GetOrdersNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersNoConnectionMappable {
  @override
  String toString() {
    return GetOrdersNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetOrdersNoConnection,
    );
  }
}

class GetOrdersTimedOutMapper extends ClassMapperBase<GetOrdersTimedOut> {
  GetOrdersTimedOutMapper._();

  static GetOrdersTimedOutMapper? _instance;
  static GetOrdersTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersTimedOutMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersTimedOut';

  @override
  final MappableFields<GetOrdersTimedOut> fields = const {};

  static GetOrdersTimedOut _instantiate(DecodingData data) {
    return GetOrdersTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersTimedOutMappable {
  @override
  String toString() {
    return GetOrdersTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetOrdersTimedOut,
    );
  }
}

class GetOrdersForbiddenMapper extends ClassMapperBase<GetOrdersForbidden> {
  GetOrdersForbiddenMapper._();

  static GetOrdersForbiddenMapper? _instance;
  static GetOrdersForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersForbiddenMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersForbidden';

  @override
  final MappableFields<GetOrdersForbidden> fields = const {};

  static GetOrdersForbidden _instantiate(DecodingData data) {
    return GetOrdersForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersForbiddenMappable {
  @override
  String toString() {
    return GetOrdersForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetOrdersForbidden,
    );
  }
}

class GetOrdersCursorNotFoundMapper
    extends ClassMapperBase<GetOrdersCursorNotFound> {
  GetOrdersCursorNotFoundMapper._();

  static GetOrdersCursorNotFoundMapper? _instance;
  static GetOrdersCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetOrdersCursorNotFoundMapper._(),
      );
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersCursorNotFound';

  @override
  final MappableFields<GetOrdersCursorNotFound> fields = const {};

  static GetOrdersCursorNotFound _instantiate(DecodingData data) {
    return GetOrdersCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersCursorNotFoundMappable {
  @override
  String toString() {
    return GetOrdersCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetOrdersCursorNotFound,
    );
  }
}

class GetOrdersRejectedMapper extends ClassMapperBase<GetOrdersRejected> {
  GetOrdersRejectedMapper._();

  static GetOrdersRejectedMapper? _instance;
  static GetOrdersRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersRejectedMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersRejected';

  static Option<String> _$message(GetOrdersRejected v) => v.message;
  static const Field<GetOrdersRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetOrdersRejected> fields = const {#message: _f$message};

  static GetOrdersRejected _instantiate(DecodingData data) {
    return GetOrdersRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersRejectedMappable {
  @override
  String toString() {
    return GetOrdersRejectedMapper.ensureInitialized().stringifyValue(
      this as GetOrdersRejected,
    );
  }
}

class GetOrdersMalformedRowMapper
    extends ClassMapperBase<GetOrdersMalformedRow> {
  GetOrdersMalformedRowMapper._();

  static GetOrdersMalformedRowMapper? _instance;
  static GetOrdersMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersMalformedRowMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersMalformedRow';

  static MappingFailure _$failure(GetOrdersMalformedRow v) => v.failure;
  static const Field<GetOrdersMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetOrdersMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetOrdersMalformedRow _instantiate(DecodingData data) {
    return GetOrdersMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersMalformedRowMappable {
  @override
  String toString() {
    return GetOrdersMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetOrdersMalformedRow,
    );
  }
}

class GetOrdersRateLimitedMapper extends ClassMapperBase<GetOrdersRateLimited> {
  GetOrdersRateLimitedMapper._();

  static GetOrdersRateLimitedMapper? _instance;
  static GetOrdersRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersRateLimitedMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersRateLimited';

  @override
  final MappableFields<GetOrdersRateLimited> fields = const {};

  static GetOrdersRateLimited _instantiate(DecodingData data) {
    return GetOrdersRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersRateLimitedMappable {
  @override
  String toString() {
    return GetOrdersRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetOrdersRateLimited,
    );
  }
}

class GetOrdersServerErrorMapper extends ClassMapperBase<GetOrdersServerError> {
  GetOrdersServerErrorMapper._();

  static GetOrdersServerErrorMapper? _instance;
  static GetOrdersServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersServerErrorMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersServerError';

  static int _$statusCode(GetOrdersServerError v) => v.statusCode;
  static const Field<GetOrdersServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetOrdersServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetOrdersServerError _instantiate(DecodingData data) {
    return GetOrdersServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersServerErrorMappable {
  @override
  String toString() {
    return GetOrdersServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetOrdersServerError,
    );
  }
}

class GetOrdersUnexpectedMapper extends ClassMapperBase<GetOrdersUnexpected> {
  GetOrdersUnexpectedMapper._();

  static GetOrdersUnexpectedMapper? _instance;
  static GetOrdersUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetOrdersUnexpectedMapper._());
      GetOrdersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetOrdersUnexpected';

  static Object _$error(GetOrdersUnexpected v) => v.error;
  static const Field<GetOrdersUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetOrdersUnexpected v) => v.stackTrace;
  static const Field<GetOrdersUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetOrdersUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetOrdersUnexpected _instantiate(DecodingData data) {
    return GetOrdersUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetOrdersUnexpectedMappable {
  @override
  String toString() {
    return GetOrdersUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetOrdersUnexpected,
    );
  }
}

