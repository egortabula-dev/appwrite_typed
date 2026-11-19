// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_posts_exception.dart';

class GetPostsExceptionMapper extends ClassMapperBase<GetPostsException> {
  GetPostsExceptionMapper._();

  static GetPostsExceptionMapper? _instance;
  static GetPostsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsExceptionMapper._());
      GetPostsNoConnectionMapper.ensureInitialized();
      GetPostsTimedOutMapper.ensureInitialized();
      GetPostsForbiddenMapper.ensureInitialized();
      GetPostsCursorNotFoundMapper.ensureInitialized();
      GetPostsRejectedMapper.ensureInitialized();
      GetPostsRateLimitedMapper.ensureInitialized();
      GetPostsServerErrorMapper.ensureInitialized();
      GetPostsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsException';

  @override
  final MappableFields<GetPostsException> fields = const {};

  static GetPostsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetPostsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsExceptionMappable {}

class GetPostsNoConnectionMapper extends ClassMapperBase<GetPostsNoConnection> {
  GetPostsNoConnectionMapper._();

  static GetPostsNoConnectionMapper? _instance;
  static GetPostsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsNoConnectionMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsNoConnection';

  @override
  final MappableFields<GetPostsNoConnection> fields = const {};

  static GetPostsNoConnection _instantiate(DecodingData data) {
    return GetPostsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsNoConnectionMappable {
  @override
  String toString() {
    return GetPostsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetPostsNoConnection,
    );
  }
}

class GetPostsTimedOutMapper extends ClassMapperBase<GetPostsTimedOut> {
  GetPostsTimedOutMapper._();

  static GetPostsTimedOutMapper? _instance;
  static GetPostsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsTimedOutMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsTimedOut';

  @override
  final MappableFields<GetPostsTimedOut> fields = const {};

  static GetPostsTimedOut _instantiate(DecodingData data) {
    return GetPostsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsTimedOutMappable {
  @override
  String toString() {
    return GetPostsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetPostsTimedOut,
    );
  }
}

class GetPostsForbiddenMapper extends ClassMapperBase<GetPostsForbidden> {
  GetPostsForbiddenMapper._();

  static GetPostsForbiddenMapper? _instance;
  static GetPostsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsForbiddenMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsForbidden';

  @override
  final MappableFields<GetPostsForbidden> fields = const {};

  static GetPostsForbidden _instantiate(DecodingData data) {
    return GetPostsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsForbiddenMappable {
  @override
  String toString() {
    return GetPostsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetPostsForbidden,
    );
  }
}

class GetPostsCursorNotFoundMapper
    extends ClassMapperBase<GetPostsCursorNotFound> {
  GetPostsCursorNotFoundMapper._();

  static GetPostsCursorNotFoundMapper? _instance;
  static GetPostsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsCursorNotFoundMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsCursorNotFound';

  @override
  final MappableFields<GetPostsCursorNotFound> fields = const {};

  static GetPostsCursorNotFound _instantiate(DecodingData data) {
    return GetPostsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsCursorNotFoundMappable {
  @override
  String toString() {
    return GetPostsCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetPostsCursorNotFound,
    );
  }
}

class GetPostsRejectedMapper extends ClassMapperBase<GetPostsRejected> {
  GetPostsRejectedMapper._();

  static GetPostsRejectedMapper? _instance;
  static GetPostsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsRejectedMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsRejected';

  static Option<String> _$message(GetPostsRejected v) => v.message;
  static const Field<GetPostsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetPostsRejected> fields = const {#message: _f$message};

  static GetPostsRejected _instantiate(DecodingData data) {
    return GetPostsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsRejectedMappable {
  @override
  String toString() {
    return GetPostsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetPostsRejected,
    );
  }
}

class GetPostsRateLimitedMapper extends ClassMapperBase<GetPostsRateLimited> {
  GetPostsRateLimitedMapper._();

  static GetPostsRateLimitedMapper? _instance;
  static GetPostsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsRateLimitedMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsRateLimited';

  @override
  final MappableFields<GetPostsRateLimited> fields = const {};

  static GetPostsRateLimited _instantiate(DecodingData data) {
    return GetPostsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsRateLimitedMappable {
  @override
  String toString() {
    return GetPostsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetPostsRateLimited,
    );
  }
}

class GetPostsServerErrorMapper extends ClassMapperBase<GetPostsServerError> {
  GetPostsServerErrorMapper._();

  static GetPostsServerErrorMapper? _instance;
  static GetPostsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsServerErrorMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsServerError';

  static int _$statusCode(GetPostsServerError v) => v.statusCode;
  static const Field<GetPostsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetPostsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetPostsServerError _instantiate(DecodingData data) {
    return GetPostsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsServerErrorMappable {
  @override
  String toString() {
    return GetPostsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetPostsServerError,
    );
  }
}

class GetPostsUnexpectedMapper extends ClassMapperBase<GetPostsUnexpected> {
  GetPostsUnexpectedMapper._();

  static GetPostsUnexpectedMapper? _instance;
  static GetPostsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostsUnexpectedMapper._());
      GetPostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostsUnexpected';

  static Object _$error(GetPostsUnexpected v) => v.error;
  static const Field<GetPostsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetPostsUnexpected v) => v.stackTrace;
  static const Field<GetPostsUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetPostsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetPostsUnexpected _instantiate(DecodingData data) {
    return GetPostsUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostsUnexpectedMappable {
  @override
  String toString() {
    return GetPostsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetPostsUnexpected,
    );
  }
}

