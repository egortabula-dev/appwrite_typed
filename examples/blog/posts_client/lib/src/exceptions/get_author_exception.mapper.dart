// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_author_exception.dart';

class GetAuthorExceptionMapper extends ClassMapperBase<GetAuthorException> {
  GetAuthorExceptionMapper._();

  static GetAuthorExceptionMapper? _instance;
  static GetAuthorExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorExceptionMapper._());
      GetAuthorNoConnectionMapper.ensureInitialized();
      GetAuthorTimedOutMapper.ensureInitialized();
      GetAuthorNotFoundMapper.ensureInitialized();
      GetAuthorForbiddenMapper.ensureInitialized();
      GetAuthorMalformedRowMapper.ensureInitialized();
      GetAuthorRateLimitedMapper.ensureInitialized();
      GetAuthorServerErrorMapper.ensureInitialized();
      GetAuthorUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorException';

  @override
  final MappableFields<GetAuthorException> fields = const {};

  static GetAuthorException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetAuthorException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorExceptionMappable {}

class GetAuthorNoConnectionMapper
    extends ClassMapperBase<GetAuthorNoConnection> {
  GetAuthorNoConnectionMapper._();

  static GetAuthorNoConnectionMapper? _instance;
  static GetAuthorNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorNoConnectionMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorNoConnection';

  @override
  final MappableFields<GetAuthorNoConnection> fields = const {};

  static GetAuthorNoConnection _instantiate(DecodingData data) {
    return GetAuthorNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorNoConnectionMappable {
  @override
  String toString() {
    return GetAuthorNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetAuthorNoConnection,
    );
  }
}

class GetAuthorTimedOutMapper extends ClassMapperBase<GetAuthorTimedOut> {
  GetAuthorTimedOutMapper._();

  static GetAuthorTimedOutMapper? _instance;
  static GetAuthorTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorTimedOutMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorTimedOut';

  @override
  final MappableFields<GetAuthorTimedOut> fields = const {};

  static GetAuthorTimedOut _instantiate(DecodingData data) {
    return GetAuthorTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorTimedOutMappable {
  @override
  String toString() {
    return GetAuthorTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetAuthorTimedOut,
    );
  }
}

class GetAuthorNotFoundMapper extends ClassMapperBase<GetAuthorNotFound> {
  GetAuthorNotFoundMapper._();

  static GetAuthorNotFoundMapper? _instance;
  static GetAuthorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorNotFoundMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorNotFound';

  @override
  final MappableFields<GetAuthorNotFound> fields = const {};

  static GetAuthorNotFound _instantiate(DecodingData data) {
    return GetAuthorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorNotFoundMappable {
  @override
  String toString() {
    return GetAuthorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetAuthorNotFound,
    );
  }
}

class GetAuthorForbiddenMapper extends ClassMapperBase<GetAuthorForbidden> {
  GetAuthorForbiddenMapper._();

  static GetAuthorForbiddenMapper? _instance;
  static GetAuthorForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorForbiddenMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorForbidden';

  @override
  final MappableFields<GetAuthorForbidden> fields = const {};

  static GetAuthorForbidden _instantiate(DecodingData data) {
    return GetAuthorForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorForbiddenMappable {
  @override
  String toString() {
    return GetAuthorForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetAuthorForbidden,
    );
  }
}

class GetAuthorMalformedRowMapper
    extends ClassMapperBase<GetAuthorMalformedRow> {
  GetAuthorMalformedRowMapper._();

  static GetAuthorMalformedRowMapper? _instance;
  static GetAuthorMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorMalformedRowMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorMalformedRow';

  static MappingFailure _$failure(GetAuthorMalformedRow v) => v.failure;
  static const Field<GetAuthorMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetAuthorMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetAuthorMalformedRow _instantiate(DecodingData data) {
    return GetAuthorMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorMalformedRowMappable {
  @override
  String toString() {
    return GetAuthorMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetAuthorMalformedRow,
    );
  }
}

class GetAuthorRateLimitedMapper extends ClassMapperBase<GetAuthorRateLimited> {
  GetAuthorRateLimitedMapper._();

  static GetAuthorRateLimitedMapper? _instance;
  static GetAuthorRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorRateLimitedMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorRateLimited';

  @override
  final MappableFields<GetAuthorRateLimited> fields = const {};

  static GetAuthorRateLimited _instantiate(DecodingData data) {
    return GetAuthorRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorRateLimitedMappable {
  @override
  String toString() {
    return GetAuthorRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetAuthorRateLimited,
    );
  }
}

class GetAuthorServerErrorMapper extends ClassMapperBase<GetAuthorServerError> {
  GetAuthorServerErrorMapper._();

  static GetAuthorServerErrorMapper? _instance;
  static GetAuthorServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorServerErrorMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorServerError';

  static int _$statusCode(GetAuthorServerError v) => v.statusCode;
  static const Field<GetAuthorServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetAuthorServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetAuthorServerError _instantiate(DecodingData data) {
    return GetAuthorServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorServerErrorMappable {
  @override
  String toString() {
    return GetAuthorServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetAuthorServerError,
    );
  }
}

class GetAuthorUnexpectedMapper extends ClassMapperBase<GetAuthorUnexpected> {
  GetAuthorUnexpectedMapper._();

  static GetAuthorUnexpectedMapper? _instance;
  static GetAuthorUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorUnexpectedMapper._());
      GetAuthorExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorUnexpected';

  static Object _$error(GetAuthorUnexpected v) => v.error;
  static const Field<GetAuthorUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetAuthorUnexpected v) => v.stackTrace;
  static const Field<GetAuthorUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetAuthorUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetAuthorUnexpected _instantiate(DecodingData data) {
    return GetAuthorUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorUnexpectedMappable {
  @override
  String toString() {
    return GetAuthorUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetAuthorUnexpected,
    );
  }
}

