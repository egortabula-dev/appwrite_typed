// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_stores_exception.dart';

class GetStoresExceptionMapper extends ClassMapperBase<GetStoresException> {
  GetStoresExceptionMapper._();

  static GetStoresExceptionMapper? _instance;
  static GetStoresExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresExceptionMapper._());
      GetStoresNoConnectionMapper.ensureInitialized();
      GetStoresTimedOutMapper.ensureInitialized();
      GetStoresForbiddenMapper.ensureInitialized();
      GetStoresCursorNotFoundMapper.ensureInitialized();
      GetStoresRejectedMapper.ensureInitialized();
      GetStoresRateLimitedMapper.ensureInitialized();
      GetStoresServerErrorMapper.ensureInitialized();
      GetStoresUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresException';

  @override
  final MappableFields<GetStoresException> fields = const {};

  static GetStoresException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetStoresException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresExceptionMappable {}

class GetStoresNoConnectionMapper
    extends ClassMapperBase<GetStoresNoConnection> {
  GetStoresNoConnectionMapper._();

  static GetStoresNoConnectionMapper? _instance;
  static GetStoresNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresNoConnectionMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresNoConnection';

  @override
  final MappableFields<GetStoresNoConnection> fields = const {};

  static GetStoresNoConnection _instantiate(DecodingData data) {
    return GetStoresNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresNoConnectionMappable {
  @override
  String toString() {
    return GetStoresNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetStoresNoConnection,
    );
  }
}

class GetStoresTimedOutMapper extends ClassMapperBase<GetStoresTimedOut> {
  GetStoresTimedOutMapper._();

  static GetStoresTimedOutMapper? _instance;
  static GetStoresTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresTimedOutMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresTimedOut';

  @override
  final MappableFields<GetStoresTimedOut> fields = const {};

  static GetStoresTimedOut _instantiate(DecodingData data) {
    return GetStoresTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresTimedOutMappable {
  @override
  String toString() {
    return GetStoresTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetStoresTimedOut,
    );
  }
}

class GetStoresForbiddenMapper extends ClassMapperBase<GetStoresForbidden> {
  GetStoresForbiddenMapper._();

  static GetStoresForbiddenMapper? _instance;
  static GetStoresForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresForbiddenMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresForbidden';

  @override
  final MappableFields<GetStoresForbidden> fields = const {};

  static GetStoresForbidden _instantiate(DecodingData data) {
    return GetStoresForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresForbiddenMappable {
  @override
  String toString() {
    return GetStoresForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetStoresForbidden,
    );
  }
}

class GetStoresCursorNotFoundMapper
    extends ClassMapperBase<GetStoresCursorNotFound> {
  GetStoresCursorNotFoundMapper._();

  static GetStoresCursorNotFoundMapper? _instance;
  static GetStoresCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetStoresCursorNotFoundMapper._(),
      );
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresCursorNotFound';

  @override
  final MappableFields<GetStoresCursorNotFound> fields = const {};

  static GetStoresCursorNotFound _instantiate(DecodingData data) {
    return GetStoresCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresCursorNotFoundMappable {
  @override
  String toString() {
    return GetStoresCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetStoresCursorNotFound,
    );
  }
}

class GetStoresRejectedMapper extends ClassMapperBase<GetStoresRejected> {
  GetStoresRejectedMapper._();

  static GetStoresRejectedMapper? _instance;
  static GetStoresRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresRejectedMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresRejected';

  static Option<String> _$message(GetStoresRejected v) => v.message;
  static const Field<GetStoresRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetStoresRejected> fields = const {#message: _f$message};

  static GetStoresRejected _instantiate(DecodingData data) {
    return GetStoresRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresRejectedMappable {
  @override
  String toString() {
    return GetStoresRejectedMapper.ensureInitialized().stringifyValue(
      this as GetStoresRejected,
    );
  }
}

class GetStoresRateLimitedMapper extends ClassMapperBase<GetStoresRateLimited> {
  GetStoresRateLimitedMapper._();

  static GetStoresRateLimitedMapper? _instance;
  static GetStoresRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresRateLimitedMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresRateLimited';

  @override
  final MappableFields<GetStoresRateLimited> fields = const {};

  static GetStoresRateLimited _instantiate(DecodingData data) {
    return GetStoresRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresRateLimitedMappable {
  @override
  String toString() {
    return GetStoresRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetStoresRateLimited,
    );
  }
}

class GetStoresServerErrorMapper extends ClassMapperBase<GetStoresServerError> {
  GetStoresServerErrorMapper._();

  static GetStoresServerErrorMapper? _instance;
  static GetStoresServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresServerErrorMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresServerError';

  static int _$statusCode(GetStoresServerError v) => v.statusCode;
  static const Field<GetStoresServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetStoresServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetStoresServerError _instantiate(DecodingData data) {
    return GetStoresServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresServerErrorMappable {
  @override
  String toString() {
    return GetStoresServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetStoresServerError,
    );
  }
}

class GetStoresUnexpectedMapper extends ClassMapperBase<GetStoresUnexpected> {
  GetStoresUnexpectedMapper._();

  static GetStoresUnexpectedMapper? _instance;
  static GetStoresUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoresUnexpectedMapper._());
      GetStoresExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoresUnexpected';

  static Object _$error(GetStoresUnexpected v) => v.error;
  static const Field<GetStoresUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetStoresUnexpected v) => v.stackTrace;
  static const Field<GetStoresUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetStoresUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetStoresUnexpected _instantiate(DecodingData data) {
    return GetStoresUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoresUnexpectedMappable {
  @override
  String toString() {
    return GetStoresUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetStoresUnexpected,
    );
  }
}

