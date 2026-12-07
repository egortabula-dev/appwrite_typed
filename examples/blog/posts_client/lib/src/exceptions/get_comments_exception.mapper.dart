// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_comments_exception.dart';

class GetCommentsExceptionMapper extends ClassMapperBase<GetCommentsException> {
  GetCommentsExceptionMapper._();

  static GetCommentsExceptionMapper? _instance;
  static GetCommentsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsExceptionMapper._());
      GetCommentsNoConnectionMapper.ensureInitialized();
      GetCommentsTimedOutMapper.ensureInitialized();
      GetCommentsForbiddenMapper.ensureInitialized();
      GetCommentsCursorNotFoundMapper.ensureInitialized();
      GetCommentsRejectedMapper.ensureInitialized();
      GetCommentsRateLimitedMapper.ensureInitialized();
      GetCommentsServerErrorMapper.ensureInitialized();
      GetCommentsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsException';

  @override
  final MappableFields<GetCommentsException> fields = const {};

  static GetCommentsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetCommentsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsExceptionMappable {}

class GetCommentsNoConnectionMapper
    extends ClassMapperBase<GetCommentsNoConnection> {
  GetCommentsNoConnectionMapper._();

  static GetCommentsNoConnectionMapper? _instance;
  static GetCommentsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetCommentsNoConnectionMapper._(),
      );
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsNoConnection';

  @override
  final MappableFields<GetCommentsNoConnection> fields = const {};

  static GetCommentsNoConnection _instantiate(DecodingData data) {
    return GetCommentsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsNoConnectionMappable {
  @override
  String toString() {
    return GetCommentsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetCommentsNoConnection,
    );
  }
}

class GetCommentsTimedOutMapper extends ClassMapperBase<GetCommentsTimedOut> {
  GetCommentsTimedOutMapper._();

  static GetCommentsTimedOutMapper? _instance;
  static GetCommentsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsTimedOutMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsTimedOut';

  @override
  final MappableFields<GetCommentsTimedOut> fields = const {};

  static GetCommentsTimedOut _instantiate(DecodingData data) {
    return GetCommentsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsTimedOutMappable {
  @override
  String toString() {
    return GetCommentsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetCommentsTimedOut,
    );
  }
}

class GetCommentsForbiddenMapper extends ClassMapperBase<GetCommentsForbidden> {
  GetCommentsForbiddenMapper._();

  static GetCommentsForbiddenMapper? _instance;
  static GetCommentsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsForbiddenMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsForbidden';

  @override
  final MappableFields<GetCommentsForbidden> fields = const {};

  static GetCommentsForbidden _instantiate(DecodingData data) {
    return GetCommentsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsForbiddenMappable {
  @override
  String toString() {
    return GetCommentsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetCommentsForbidden,
    );
  }
}

class GetCommentsCursorNotFoundMapper
    extends ClassMapperBase<GetCommentsCursorNotFound> {
  GetCommentsCursorNotFoundMapper._();

  static GetCommentsCursorNotFoundMapper? _instance;
  static GetCommentsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetCommentsCursorNotFoundMapper._(),
      );
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsCursorNotFound';

  @override
  final MappableFields<GetCommentsCursorNotFound> fields = const {};

  static GetCommentsCursorNotFound _instantiate(DecodingData data) {
    return GetCommentsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsCursorNotFoundMappable {
  @override
  String toString() {
    return GetCommentsCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetCommentsCursorNotFound,
    );
  }
}

class GetCommentsRejectedMapper extends ClassMapperBase<GetCommentsRejected> {
  GetCommentsRejectedMapper._();

  static GetCommentsRejectedMapper? _instance;
  static GetCommentsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsRejectedMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsRejected';

  static Option<String> _$message(GetCommentsRejected v) => v.message;
  static const Field<GetCommentsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetCommentsRejected> fields = const {
    #message: _f$message,
  };

  static GetCommentsRejected _instantiate(DecodingData data) {
    return GetCommentsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsRejectedMappable {
  @override
  String toString() {
    return GetCommentsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetCommentsRejected,
    );
  }
}

class GetCommentsRateLimitedMapper
    extends ClassMapperBase<GetCommentsRateLimited> {
  GetCommentsRateLimitedMapper._();

  static GetCommentsRateLimitedMapper? _instance;
  static GetCommentsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsRateLimitedMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsRateLimited';

  @override
  final MappableFields<GetCommentsRateLimited> fields = const {};

  static GetCommentsRateLimited _instantiate(DecodingData data) {
    return GetCommentsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsRateLimitedMappable {
  @override
  String toString() {
    return GetCommentsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetCommentsRateLimited,
    );
  }
}

class GetCommentsServerErrorMapper
    extends ClassMapperBase<GetCommentsServerError> {
  GetCommentsServerErrorMapper._();

  static GetCommentsServerErrorMapper? _instance;
  static GetCommentsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsServerErrorMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsServerError';

  static int _$statusCode(GetCommentsServerError v) => v.statusCode;
  static const Field<GetCommentsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetCommentsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetCommentsServerError _instantiate(DecodingData data) {
    return GetCommentsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsServerErrorMappable {
  @override
  String toString() {
    return GetCommentsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetCommentsServerError,
    );
  }
}

class GetCommentsUnexpectedMapper
    extends ClassMapperBase<GetCommentsUnexpected> {
  GetCommentsUnexpectedMapper._();

  static GetCommentsUnexpectedMapper? _instance;
  static GetCommentsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentsUnexpectedMapper._());
      GetCommentsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentsUnexpected';

  static Object _$error(GetCommentsUnexpected v) => v.error;
  static const Field<GetCommentsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetCommentsUnexpected v) => v.stackTrace;
  static const Field<GetCommentsUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetCommentsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetCommentsUnexpected _instantiate(DecodingData data) {
    return GetCommentsUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentsUnexpectedMappable {
  @override
  String toString() {
    return GetCommentsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetCommentsUnexpected,
    );
  }
}

