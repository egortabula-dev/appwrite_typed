// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_user_exception.dart';

class GetUserExceptionMapper extends ClassMapperBase<GetUserException> {
  GetUserExceptionMapper._();

  static GetUserExceptionMapper? _instance;
  static GetUserExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserExceptionMapper._());
      GetUserNoConnectionMapper.ensureInitialized();
      GetUserTimedOutMapper.ensureInitialized();
      GetUserNotFoundMapper.ensureInitialized();
      GetUserForbiddenMapper.ensureInitialized();
      GetUserMalformedRowMapper.ensureInitialized();
      GetUserRateLimitedMapper.ensureInitialized();
      GetUserServerErrorMapper.ensureInitialized();
      GetUserUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserException';

  @override
  final MappableFields<GetUserException> fields = const {};

  static GetUserException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetUserException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserExceptionMappable {}

class GetUserNoConnectionMapper extends ClassMapperBase<GetUserNoConnection> {
  GetUserNoConnectionMapper._();

  static GetUserNoConnectionMapper? _instance;
  static GetUserNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserNoConnectionMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserNoConnection';

  @override
  final MappableFields<GetUserNoConnection> fields = const {};

  static GetUserNoConnection _instantiate(DecodingData data) {
    return GetUserNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserNoConnectionMappable {
  @override
  String toString() {
    return GetUserNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetUserNoConnection,
    );
  }
}

class GetUserTimedOutMapper extends ClassMapperBase<GetUserTimedOut> {
  GetUserTimedOutMapper._();

  static GetUserTimedOutMapper? _instance;
  static GetUserTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserTimedOutMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserTimedOut';

  @override
  final MappableFields<GetUserTimedOut> fields = const {};

  static GetUserTimedOut _instantiate(DecodingData data) {
    return GetUserTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserTimedOutMappable {
  @override
  String toString() {
    return GetUserTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetUserTimedOut,
    );
  }
}

class GetUserNotFoundMapper extends ClassMapperBase<GetUserNotFound> {
  GetUserNotFoundMapper._();

  static GetUserNotFoundMapper? _instance;
  static GetUserNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserNotFoundMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserNotFound';

  @override
  final MappableFields<GetUserNotFound> fields = const {};

  static GetUserNotFound _instantiate(DecodingData data) {
    return GetUserNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserNotFoundMappable {
  @override
  String toString() {
    return GetUserNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetUserNotFound,
    );
  }
}

class GetUserForbiddenMapper extends ClassMapperBase<GetUserForbidden> {
  GetUserForbiddenMapper._();

  static GetUserForbiddenMapper? _instance;
  static GetUserForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserForbiddenMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserForbidden';

  @override
  final MappableFields<GetUserForbidden> fields = const {};

  static GetUserForbidden _instantiate(DecodingData data) {
    return GetUserForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserForbiddenMappable {
  @override
  String toString() {
    return GetUserForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetUserForbidden,
    );
  }
}

class GetUserMalformedRowMapper extends ClassMapperBase<GetUserMalformedRow> {
  GetUserMalformedRowMapper._();

  static GetUserMalformedRowMapper? _instance;
  static GetUserMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserMalformedRowMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserMalformedRow';

  static MappingFailure _$failure(GetUserMalformedRow v) => v.failure;
  static const Field<GetUserMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetUserMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetUserMalformedRow _instantiate(DecodingData data) {
    return GetUserMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserMalformedRowMappable {
  @override
  String toString() {
    return GetUserMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetUserMalformedRow,
    );
  }
}

class GetUserRateLimitedMapper extends ClassMapperBase<GetUserRateLimited> {
  GetUserRateLimitedMapper._();

  static GetUserRateLimitedMapper? _instance;
  static GetUserRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserRateLimitedMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserRateLimited';

  @override
  final MappableFields<GetUserRateLimited> fields = const {};

  static GetUserRateLimited _instantiate(DecodingData data) {
    return GetUserRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserRateLimitedMappable {
  @override
  String toString() {
    return GetUserRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetUserRateLimited,
    );
  }
}

class GetUserServerErrorMapper extends ClassMapperBase<GetUserServerError> {
  GetUserServerErrorMapper._();

  static GetUserServerErrorMapper? _instance;
  static GetUserServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserServerErrorMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserServerError';

  static int _$statusCode(GetUserServerError v) => v.statusCode;
  static const Field<GetUserServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetUserServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetUserServerError _instantiate(DecodingData data) {
    return GetUserServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserServerErrorMappable {
  @override
  String toString() {
    return GetUserServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetUserServerError,
    );
  }
}

class GetUserUnexpectedMapper extends ClassMapperBase<GetUserUnexpected> {
  GetUserUnexpectedMapper._();

  static GetUserUnexpectedMapper? _instance;
  static GetUserUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUserUnexpectedMapper._());
      GetUserExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUserUnexpected';

  static Object _$error(GetUserUnexpected v) => v.error;
  static const Field<GetUserUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetUserUnexpected v) => v.stackTrace;
  static const Field<GetUserUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetUserUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetUserUnexpected _instantiate(DecodingData data) {
    return GetUserUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUserUnexpectedMappable {
  @override
  String toString() {
    return GetUserUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetUserUnexpected,
    );
  }
}

