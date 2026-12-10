// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_store_exception.dart';

class GetStoreExceptionMapper extends ClassMapperBase<GetStoreException> {
  GetStoreExceptionMapper._();

  static GetStoreExceptionMapper? _instance;
  static GetStoreExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreExceptionMapper._());
      GetStoreNoConnectionMapper.ensureInitialized();
      GetStoreTimedOutMapper.ensureInitialized();
      GetStoreNotFoundMapper.ensureInitialized();
      GetStoreForbiddenMapper.ensureInitialized();
      GetStoreMalformedRowMapper.ensureInitialized();
      GetStoreRateLimitedMapper.ensureInitialized();
      GetStoreServerErrorMapper.ensureInitialized();
      GetStoreUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreException';

  @override
  final MappableFields<GetStoreException> fields = const {};

  static GetStoreException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetStoreException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreExceptionMappable {}

class GetStoreNoConnectionMapper extends ClassMapperBase<GetStoreNoConnection> {
  GetStoreNoConnectionMapper._();

  static GetStoreNoConnectionMapper? _instance;
  static GetStoreNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreNoConnectionMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreNoConnection';

  @override
  final MappableFields<GetStoreNoConnection> fields = const {};

  static GetStoreNoConnection _instantiate(DecodingData data) {
    return GetStoreNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreNoConnectionMappable {
  @override
  String toString() {
    return GetStoreNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetStoreNoConnection,
    );
  }
}

class GetStoreTimedOutMapper extends ClassMapperBase<GetStoreTimedOut> {
  GetStoreTimedOutMapper._();

  static GetStoreTimedOutMapper? _instance;
  static GetStoreTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreTimedOutMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreTimedOut';

  @override
  final MappableFields<GetStoreTimedOut> fields = const {};

  static GetStoreTimedOut _instantiate(DecodingData data) {
    return GetStoreTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreTimedOutMappable {
  @override
  String toString() {
    return GetStoreTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetStoreTimedOut,
    );
  }
}

class GetStoreNotFoundMapper extends ClassMapperBase<GetStoreNotFound> {
  GetStoreNotFoundMapper._();

  static GetStoreNotFoundMapper? _instance;
  static GetStoreNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreNotFoundMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreNotFound';

  @override
  final MappableFields<GetStoreNotFound> fields = const {};

  static GetStoreNotFound _instantiate(DecodingData data) {
    return GetStoreNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreNotFoundMappable {
  @override
  String toString() {
    return GetStoreNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetStoreNotFound,
    );
  }
}

class GetStoreForbiddenMapper extends ClassMapperBase<GetStoreForbidden> {
  GetStoreForbiddenMapper._();

  static GetStoreForbiddenMapper? _instance;
  static GetStoreForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreForbiddenMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreForbidden';

  @override
  final MappableFields<GetStoreForbidden> fields = const {};

  static GetStoreForbidden _instantiate(DecodingData data) {
    return GetStoreForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreForbiddenMappable {
  @override
  String toString() {
    return GetStoreForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetStoreForbidden,
    );
  }
}

class GetStoreMalformedRowMapper extends ClassMapperBase<GetStoreMalformedRow> {
  GetStoreMalformedRowMapper._();

  static GetStoreMalformedRowMapper? _instance;
  static GetStoreMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreMalformedRowMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreMalformedRow';

  static MappingFailure _$failure(GetStoreMalformedRow v) => v.failure;
  static const Field<GetStoreMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetStoreMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetStoreMalformedRow _instantiate(DecodingData data) {
    return GetStoreMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreMalformedRowMappable {
  @override
  String toString() {
    return GetStoreMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetStoreMalformedRow,
    );
  }
}

class GetStoreRateLimitedMapper extends ClassMapperBase<GetStoreRateLimited> {
  GetStoreRateLimitedMapper._();

  static GetStoreRateLimitedMapper? _instance;
  static GetStoreRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreRateLimitedMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreRateLimited';

  @override
  final MappableFields<GetStoreRateLimited> fields = const {};

  static GetStoreRateLimited _instantiate(DecodingData data) {
    return GetStoreRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreRateLimitedMappable {
  @override
  String toString() {
    return GetStoreRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetStoreRateLimited,
    );
  }
}

class GetStoreServerErrorMapper extends ClassMapperBase<GetStoreServerError> {
  GetStoreServerErrorMapper._();

  static GetStoreServerErrorMapper? _instance;
  static GetStoreServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreServerErrorMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreServerError';

  static int _$statusCode(GetStoreServerError v) => v.statusCode;
  static const Field<GetStoreServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetStoreServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetStoreServerError _instantiate(DecodingData data) {
    return GetStoreServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreServerErrorMappable {
  @override
  String toString() {
    return GetStoreServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetStoreServerError,
    );
  }
}

class GetStoreUnexpectedMapper extends ClassMapperBase<GetStoreUnexpected> {
  GetStoreUnexpectedMapper._();

  static GetStoreUnexpectedMapper? _instance;
  static GetStoreUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetStoreUnexpectedMapper._());
      GetStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetStoreUnexpected';

  static Object _$error(GetStoreUnexpected v) => v.error;
  static const Field<GetStoreUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetStoreUnexpected v) => v.stackTrace;
  static const Field<GetStoreUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetStoreUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetStoreUnexpected _instantiate(DecodingData data) {
    return GetStoreUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetStoreUnexpectedMappable {
  @override
  String toString() {
    return GetStoreUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetStoreUnexpected,
    );
  }
}

