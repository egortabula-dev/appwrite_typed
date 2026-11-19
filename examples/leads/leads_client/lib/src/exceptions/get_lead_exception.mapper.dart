// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_lead_exception.dart';

class GetLeadExceptionMapper extends ClassMapperBase<GetLeadException> {
  GetLeadExceptionMapper._();

  static GetLeadExceptionMapper? _instance;
  static GetLeadExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadExceptionMapper._());
      GetLeadNoConnectionMapper.ensureInitialized();
      GetLeadTimedOutMapper.ensureInitialized();
      GetLeadNotFoundMapper.ensureInitialized();
      GetLeadForbiddenMapper.ensureInitialized();
      GetLeadMalformedRowMapper.ensureInitialized();
      GetLeadRateLimitedMapper.ensureInitialized();
      GetLeadServerErrorMapper.ensureInitialized();
      GetLeadUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadException';

  @override
  final MappableFields<GetLeadException> fields = const {};

  static GetLeadException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetLeadException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadExceptionMappable {}

class GetLeadNoConnectionMapper extends ClassMapperBase<GetLeadNoConnection> {
  GetLeadNoConnectionMapper._();

  static GetLeadNoConnectionMapper? _instance;
  static GetLeadNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadNoConnectionMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadNoConnection';

  @override
  final MappableFields<GetLeadNoConnection> fields = const {};

  static GetLeadNoConnection _instantiate(DecodingData data) {
    return GetLeadNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadNoConnectionMappable {
  @override
  String toString() {
    return GetLeadNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetLeadNoConnection,
    );
  }
}

class GetLeadTimedOutMapper extends ClassMapperBase<GetLeadTimedOut> {
  GetLeadTimedOutMapper._();

  static GetLeadTimedOutMapper? _instance;
  static GetLeadTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadTimedOutMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadTimedOut';

  @override
  final MappableFields<GetLeadTimedOut> fields = const {};

  static GetLeadTimedOut _instantiate(DecodingData data) {
    return GetLeadTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadTimedOutMappable {
  @override
  String toString() {
    return GetLeadTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetLeadTimedOut,
    );
  }
}

class GetLeadNotFoundMapper extends ClassMapperBase<GetLeadNotFound> {
  GetLeadNotFoundMapper._();

  static GetLeadNotFoundMapper? _instance;
  static GetLeadNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadNotFoundMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadNotFound';

  @override
  final MappableFields<GetLeadNotFound> fields = const {};

  static GetLeadNotFound _instantiate(DecodingData data) {
    return GetLeadNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadNotFoundMappable {
  @override
  String toString() {
    return GetLeadNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetLeadNotFound,
    );
  }
}

class GetLeadForbiddenMapper extends ClassMapperBase<GetLeadForbidden> {
  GetLeadForbiddenMapper._();

  static GetLeadForbiddenMapper? _instance;
  static GetLeadForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadForbiddenMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadForbidden';

  @override
  final MappableFields<GetLeadForbidden> fields = const {};

  static GetLeadForbidden _instantiate(DecodingData data) {
    return GetLeadForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadForbiddenMappable {
  @override
  String toString() {
    return GetLeadForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetLeadForbidden,
    );
  }
}

class GetLeadMalformedRowMapper extends ClassMapperBase<GetLeadMalformedRow> {
  GetLeadMalformedRowMapper._();

  static GetLeadMalformedRowMapper? _instance;
  static GetLeadMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadMalformedRowMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadMalformedRow';

  static MappingFailure _$failure(GetLeadMalformedRow v) => v.failure;
  static const Field<GetLeadMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetLeadMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetLeadMalformedRow _instantiate(DecodingData data) {
    return GetLeadMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadMalformedRowMappable {
  @override
  String toString() {
    return GetLeadMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetLeadMalformedRow,
    );
  }
}

class GetLeadRateLimitedMapper extends ClassMapperBase<GetLeadRateLimited> {
  GetLeadRateLimitedMapper._();

  static GetLeadRateLimitedMapper? _instance;
  static GetLeadRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadRateLimitedMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadRateLimited';

  @override
  final MappableFields<GetLeadRateLimited> fields = const {};

  static GetLeadRateLimited _instantiate(DecodingData data) {
    return GetLeadRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadRateLimitedMappable {
  @override
  String toString() {
    return GetLeadRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetLeadRateLimited,
    );
  }
}

class GetLeadServerErrorMapper extends ClassMapperBase<GetLeadServerError> {
  GetLeadServerErrorMapper._();

  static GetLeadServerErrorMapper? _instance;
  static GetLeadServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadServerErrorMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadServerError';

  static int _$statusCode(GetLeadServerError v) => v.statusCode;
  static const Field<GetLeadServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetLeadServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetLeadServerError _instantiate(DecodingData data) {
    return GetLeadServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadServerErrorMappable {
  @override
  String toString() {
    return GetLeadServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetLeadServerError,
    );
  }
}

class GetLeadUnexpectedMapper extends ClassMapperBase<GetLeadUnexpected> {
  GetLeadUnexpectedMapper._();

  static GetLeadUnexpectedMapper? _instance;
  static GetLeadUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetLeadUnexpectedMapper._());
      GetLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetLeadUnexpected';

  static Object _$error(GetLeadUnexpected v) => v.error;
  static const Field<GetLeadUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetLeadUnexpected v) => v.stackTrace;
  static const Field<GetLeadUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetLeadUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetLeadUnexpected _instantiate(DecodingData data) {
    return GetLeadUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetLeadUnexpectedMappable {
  @override
  String toString() {
    return GetLeadUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetLeadUnexpected,
    );
  }
}

