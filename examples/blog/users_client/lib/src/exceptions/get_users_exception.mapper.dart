// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_users_exception.dart';

class GetUsersExceptionMapper extends ClassMapperBase<GetUsersException> {
  GetUsersExceptionMapper._();

  static GetUsersExceptionMapper? _instance;
  static GetUsersExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersExceptionMapper._());
      GetUsersNoConnectionMapper.ensureInitialized();
      GetUsersTimedOutMapper.ensureInitialized();
      GetUsersForbiddenMapper.ensureInitialized();
      GetUsersCursorNotFoundMapper.ensureInitialized();
      GetUsersRejectedMapper.ensureInitialized();
      GetUsersRateLimitedMapper.ensureInitialized();
      GetUsersServerErrorMapper.ensureInitialized();
      GetUsersUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersException';

  @override
  final MappableFields<GetUsersException> fields = const {};

  static GetUsersException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetUsersException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersExceptionMappable {}

class GetUsersNoConnectionMapper extends ClassMapperBase<GetUsersNoConnection> {
  GetUsersNoConnectionMapper._();

  static GetUsersNoConnectionMapper? _instance;
  static GetUsersNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersNoConnectionMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersNoConnection';

  @override
  final MappableFields<GetUsersNoConnection> fields = const {};

  static GetUsersNoConnection _instantiate(DecodingData data) {
    return GetUsersNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersNoConnectionMappable {
  @override
  String toString() {
    return GetUsersNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetUsersNoConnection,
    );
  }
}

class GetUsersTimedOutMapper extends ClassMapperBase<GetUsersTimedOut> {
  GetUsersTimedOutMapper._();

  static GetUsersTimedOutMapper? _instance;
  static GetUsersTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersTimedOutMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersTimedOut';

  @override
  final MappableFields<GetUsersTimedOut> fields = const {};

  static GetUsersTimedOut _instantiate(DecodingData data) {
    return GetUsersTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersTimedOutMappable {
  @override
  String toString() {
    return GetUsersTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetUsersTimedOut,
    );
  }
}

class GetUsersForbiddenMapper extends ClassMapperBase<GetUsersForbidden> {
  GetUsersForbiddenMapper._();

  static GetUsersForbiddenMapper? _instance;
  static GetUsersForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersForbiddenMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersForbidden';

  @override
  final MappableFields<GetUsersForbidden> fields = const {};

  static GetUsersForbidden _instantiate(DecodingData data) {
    return GetUsersForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersForbiddenMappable {
  @override
  String toString() {
    return GetUsersForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetUsersForbidden,
    );
  }
}

class GetUsersCursorNotFoundMapper
    extends ClassMapperBase<GetUsersCursorNotFound> {
  GetUsersCursorNotFoundMapper._();

  static GetUsersCursorNotFoundMapper? _instance;
  static GetUsersCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersCursorNotFoundMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersCursorNotFound';

  @override
  final MappableFields<GetUsersCursorNotFound> fields = const {};

  static GetUsersCursorNotFound _instantiate(DecodingData data) {
    return GetUsersCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersCursorNotFoundMappable {
  @override
  String toString() {
    return GetUsersCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetUsersCursorNotFound,
    );
  }
}

class GetUsersRejectedMapper extends ClassMapperBase<GetUsersRejected> {
  GetUsersRejectedMapper._();

  static GetUsersRejectedMapper? _instance;
  static GetUsersRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersRejectedMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersRejected';

  static Option<String> _$message(GetUsersRejected v) => v.message;
  static const Field<GetUsersRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetUsersRejected> fields = const {#message: _f$message};

  static GetUsersRejected _instantiate(DecodingData data) {
    return GetUsersRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersRejectedMappable {
  @override
  String toString() {
    return GetUsersRejectedMapper.ensureInitialized().stringifyValue(
      this as GetUsersRejected,
    );
  }
}

class GetUsersRateLimitedMapper extends ClassMapperBase<GetUsersRateLimited> {
  GetUsersRateLimitedMapper._();

  static GetUsersRateLimitedMapper? _instance;
  static GetUsersRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersRateLimitedMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersRateLimited';

  @override
  final MappableFields<GetUsersRateLimited> fields = const {};

  static GetUsersRateLimited _instantiate(DecodingData data) {
    return GetUsersRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersRateLimitedMappable {
  @override
  String toString() {
    return GetUsersRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetUsersRateLimited,
    );
  }
}

class GetUsersServerErrorMapper extends ClassMapperBase<GetUsersServerError> {
  GetUsersServerErrorMapper._();

  static GetUsersServerErrorMapper? _instance;
  static GetUsersServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersServerErrorMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersServerError';

  static int _$statusCode(GetUsersServerError v) => v.statusCode;
  static const Field<GetUsersServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetUsersServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetUsersServerError _instantiate(DecodingData data) {
    return GetUsersServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersServerErrorMappable {
  @override
  String toString() {
    return GetUsersServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetUsersServerError,
    );
  }
}

class GetUsersUnexpectedMapper extends ClassMapperBase<GetUsersUnexpected> {
  GetUsersUnexpectedMapper._();

  static GetUsersUnexpectedMapper? _instance;
  static GetUsersUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetUsersUnexpectedMapper._());
      GetUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetUsersUnexpected';

  static Object _$error(GetUsersUnexpected v) => v.error;
  static const Field<GetUsersUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetUsersUnexpected v) => v.stackTrace;
  static const Field<GetUsersUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetUsersUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetUsersUnexpected _instantiate(DecodingData data) {
    return GetUsersUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetUsersUnexpectedMappable {
  @override
  String toString() {
    return GetUsersUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetUsersUnexpected,
    );
  }
}

