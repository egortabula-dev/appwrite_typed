// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_comment_exception.dart';

class GetCommentExceptionMapper extends ClassMapperBase<GetCommentException> {
  GetCommentExceptionMapper._();

  static GetCommentExceptionMapper? _instance;
  static GetCommentExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentExceptionMapper._());
      GetCommentNoConnectionMapper.ensureInitialized();
      GetCommentTimedOutMapper.ensureInitialized();
      GetCommentNotFoundMapper.ensureInitialized();
      GetCommentForbiddenMapper.ensureInitialized();
      GetCommentMalformedRowMapper.ensureInitialized();
      GetCommentRateLimitedMapper.ensureInitialized();
      GetCommentServerErrorMapper.ensureInitialized();
      GetCommentUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentException';

  @override
  final MappableFields<GetCommentException> fields = const {};

  static GetCommentException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetCommentException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentExceptionMappable {}

class GetCommentNoConnectionMapper
    extends ClassMapperBase<GetCommentNoConnection> {
  GetCommentNoConnectionMapper._();

  static GetCommentNoConnectionMapper? _instance;
  static GetCommentNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentNoConnectionMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentNoConnection';

  @override
  final MappableFields<GetCommentNoConnection> fields = const {};

  static GetCommentNoConnection _instantiate(DecodingData data) {
    return GetCommentNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentNoConnectionMappable {
  @override
  String toString() {
    return GetCommentNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetCommentNoConnection,
    );
  }
}

class GetCommentTimedOutMapper extends ClassMapperBase<GetCommentTimedOut> {
  GetCommentTimedOutMapper._();

  static GetCommentTimedOutMapper? _instance;
  static GetCommentTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentTimedOutMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentTimedOut';

  @override
  final MappableFields<GetCommentTimedOut> fields = const {};

  static GetCommentTimedOut _instantiate(DecodingData data) {
    return GetCommentTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentTimedOutMappable {
  @override
  String toString() {
    return GetCommentTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetCommentTimedOut,
    );
  }
}

class GetCommentNotFoundMapper extends ClassMapperBase<GetCommentNotFound> {
  GetCommentNotFoundMapper._();

  static GetCommentNotFoundMapper? _instance;
  static GetCommentNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentNotFoundMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentNotFound';

  @override
  final MappableFields<GetCommentNotFound> fields = const {};

  static GetCommentNotFound _instantiate(DecodingData data) {
    return GetCommentNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentNotFoundMappable {
  @override
  String toString() {
    return GetCommentNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetCommentNotFound,
    );
  }
}

class GetCommentForbiddenMapper extends ClassMapperBase<GetCommentForbidden> {
  GetCommentForbiddenMapper._();

  static GetCommentForbiddenMapper? _instance;
  static GetCommentForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentForbiddenMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentForbidden';

  @override
  final MappableFields<GetCommentForbidden> fields = const {};

  static GetCommentForbidden _instantiate(DecodingData data) {
    return GetCommentForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentForbiddenMappable {
  @override
  String toString() {
    return GetCommentForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetCommentForbidden,
    );
  }
}

class GetCommentMalformedRowMapper
    extends ClassMapperBase<GetCommentMalformedRow> {
  GetCommentMalformedRowMapper._();

  static GetCommentMalformedRowMapper? _instance;
  static GetCommentMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentMalformedRowMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentMalformedRow';

  static MappingFailure _$failure(GetCommentMalformedRow v) => v.failure;
  static const Field<GetCommentMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetCommentMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetCommentMalformedRow _instantiate(DecodingData data) {
    return GetCommentMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentMalformedRowMappable {
  @override
  String toString() {
    return GetCommentMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetCommentMalformedRow,
    );
  }
}

class GetCommentRateLimitedMapper
    extends ClassMapperBase<GetCommentRateLimited> {
  GetCommentRateLimitedMapper._();

  static GetCommentRateLimitedMapper? _instance;
  static GetCommentRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentRateLimitedMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentRateLimited';

  @override
  final MappableFields<GetCommentRateLimited> fields = const {};

  static GetCommentRateLimited _instantiate(DecodingData data) {
    return GetCommentRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentRateLimitedMappable {
  @override
  String toString() {
    return GetCommentRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetCommentRateLimited,
    );
  }
}

class GetCommentServerErrorMapper
    extends ClassMapperBase<GetCommentServerError> {
  GetCommentServerErrorMapper._();

  static GetCommentServerErrorMapper? _instance;
  static GetCommentServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentServerErrorMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentServerError';

  static int _$statusCode(GetCommentServerError v) => v.statusCode;
  static const Field<GetCommentServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetCommentServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetCommentServerError _instantiate(DecodingData data) {
    return GetCommentServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentServerErrorMappable {
  @override
  String toString() {
    return GetCommentServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetCommentServerError,
    );
  }
}

class GetCommentUnexpectedMapper extends ClassMapperBase<GetCommentUnexpected> {
  GetCommentUnexpectedMapper._();

  static GetCommentUnexpectedMapper? _instance;
  static GetCommentUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetCommentUnexpectedMapper._());
      GetCommentExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetCommentUnexpected';

  static Object _$error(GetCommentUnexpected v) => v.error;
  static const Field<GetCommentUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetCommentUnexpected v) => v.stackTrace;
  static const Field<GetCommentUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetCommentUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetCommentUnexpected _instantiate(DecodingData data) {
    return GetCommentUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetCommentUnexpectedMappable {
  @override
  String toString() {
    return GetCommentUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetCommentUnexpected,
    );
  }
}

