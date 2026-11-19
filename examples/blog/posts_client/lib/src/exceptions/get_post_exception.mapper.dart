// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_post_exception.dart';

class GetPostExceptionMapper extends ClassMapperBase<GetPostException> {
  GetPostExceptionMapper._();

  static GetPostExceptionMapper? _instance;
  static GetPostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostExceptionMapper._());
      GetPostNoConnectionMapper.ensureInitialized();
      GetPostTimedOutMapper.ensureInitialized();
      GetPostNotFoundMapper.ensureInitialized();
      GetPostForbiddenMapper.ensureInitialized();
      GetPostMalformedRowMapper.ensureInitialized();
      GetPostRateLimitedMapper.ensureInitialized();
      GetPostServerErrorMapper.ensureInitialized();
      GetPostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostException';

  @override
  final MappableFields<GetPostException> fields = const {};

  static GetPostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetPostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostExceptionMappable {}

class GetPostNoConnectionMapper extends ClassMapperBase<GetPostNoConnection> {
  GetPostNoConnectionMapper._();

  static GetPostNoConnectionMapper? _instance;
  static GetPostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostNoConnectionMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostNoConnection';

  @override
  final MappableFields<GetPostNoConnection> fields = const {};

  static GetPostNoConnection _instantiate(DecodingData data) {
    return GetPostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostNoConnectionMappable {
  @override
  String toString() {
    return GetPostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetPostNoConnection,
    );
  }
}

class GetPostTimedOutMapper extends ClassMapperBase<GetPostTimedOut> {
  GetPostTimedOutMapper._();

  static GetPostTimedOutMapper? _instance;
  static GetPostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostTimedOutMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostTimedOut';

  @override
  final MappableFields<GetPostTimedOut> fields = const {};

  static GetPostTimedOut _instantiate(DecodingData data) {
    return GetPostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostTimedOutMappable {
  @override
  String toString() {
    return GetPostTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetPostTimedOut,
    );
  }
}

class GetPostNotFoundMapper extends ClassMapperBase<GetPostNotFound> {
  GetPostNotFoundMapper._();

  static GetPostNotFoundMapper? _instance;
  static GetPostNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostNotFoundMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostNotFound';

  @override
  final MappableFields<GetPostNotFound> fields = const {};

  static GetPostNotFound _instantiate(DecodingData data) {
    return GetPostNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostNotFoundMappable {
  @override
  String toString() {
    return GetPostNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetPostNotFound,
    );
  }
}

class GetPostForbiddenMapper extends ClassMapperBase<GetPostForbidden> {
  GetPostForbiddenMapper._();

  static GetPostForbiddenMapper? _instance;
  static GetPostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostForbiddenMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostForbidden';

  @override
  final MappableFields<GetPostForbidden> fields = const {};

  static GetPostForbidden _instantiate(DecodingData data) {
    return GetPostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostForbiddenMappable {
  @override
  String toString() {
    return GetPostForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetPostForbidden,
    );
  }
}

class GetPostMalformedRowMapper extends ClassMapperBase<GetPostMalformedRow> {
  GetPostMalformedRowMapper._();

  static GetPostMalformedRowMapper? _instance;
  static GetPostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostMalformedRowMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostMalformedRow';

  static MappingFailure _$failure(GetPostMalformedRow v) => v.failure;
  static const Field<GetPostMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetPostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetPostMalformedRow _instantiate(DecodingData data) {
    return GetPostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostMalformedRowMappable {
  @override
  String toString() {
    return GetPostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetPostMalformedRow,
    );
  }
}

class GetPostRateLimitedMapper extends ClassMapperBase<GetPostRateLimited> {
  GetPostRateLimitedMapper._();

  static GetPostRateLimitedMapper? _instance;
  static GetPostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostRateLimitedMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostRateLimited';

  @override
  final MappableFields<GetPostRateLimited> fields = const {};

  static GetPostRateLimited _instantiate(DecodingData data) {
    return GetPostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostRateLimitedMappable {
  @override
  String toString() {
    return GetPostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetPostRateLimited,
    );
  }
}

class GetPostServerErrorMapper extends ClassMapperBase<GetPostServerError> {
  GetPostServerErrorMapper._();

  static GetPostServerErrorMapper? _instance;
  static GetPostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostServerErrorMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostServerError';

  static int _$statusCode(GetPostServerError v) => v.statusCode;
  static const Field<GetPostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetPostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetPostServerError _instantiate(DecodingData data) {
    return GetPostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostServerErrorMappable {
  @override
  String toString() {
    return GetPostServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetPostServerError,
    );
  }
}

class GetPostUnexpectedMapper extends ClassMapperBase<GetPostUnexpected> {
  GetPostUnexpectedMapper._();

  static GetPostUnexpectedMapper? _instance;
  static GetPostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetPostUnexpectedMapper._());
      GetPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetPostUnexpected';

  static Object _$error(GetPostUnexpected v) => v.error;
  static const Field<GetPostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetPostUnexpected v) => v.stackTrace;
  static const Field<GetPostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetPostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetPostUnexpected _instantiate(DecodingData data) {
    return GetPostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetPostUnexpectedMappable {
  @override
  String toString() {
    return GetPostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetPostUnexpected,
    );
  }
}

