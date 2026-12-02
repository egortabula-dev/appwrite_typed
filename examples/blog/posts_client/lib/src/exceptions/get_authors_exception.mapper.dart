// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_authors_exception.dart';

class GetAuthorsExceptionMapper extends ClassMapperBase<GetAuthorsException> {
  GetAuthorsExceptionMapper._();

  static GetAuthorsExceptionMapper? _instance;
  static GetAuthorsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsExceptionMapper._());
      GetAuthorsNoConnectionMapper.ensureInitialized();
      GetAuthorsTimedOutMapper.ensureInitialized();
      GetAuthorsForbiddenMapper.ensureInitialized();
      GetAuthorsCursorNotFoundMapper.ensureInitialized();
      GetAuthorsRejectedMapper.ensureInitialized();
      GetAuthorsMalformedRowMapper.ensureInitialized();
      GetAuthorsRateLimitedMapper.ensureInitialized();
      GetAuthorsServerErrorMapper.ensureInitialized();
      GetAuthorsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsException';

  @override
  final MappableFields<GetAuthorsException> fields = const {};

  static GetAuthorsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetAuthorsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsExceptionMappable {}

class GetAuthorsNoConnectionMapper
    extends ClassMapperBase<GetAuthorsNoConnection> {
  GetAuthorsNoConnectionMapper._();

  static GetAuthorsNoConnectionMapper? _instance;
  static GetAuthorsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsNoConnectionMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsNoConnection';

  @override
  final MappableFields<GetAuthorsNoConnection> fields = const {};

  static GetAuthorsNoConnection _instantiate(DecodingData data) {
    return GetAuthorsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsNoConnectionMappable {
  @override
  String toString() {
    return GetAuthorsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsNoConnection,
    );
  }
}

class GetAuthorsTimedOutMapper extends ClassMapperBase<GetAuthorsTimedOut> {
  GetAuthorsTimedOutMapper._();

  static GetAuthorsTimedOutMapper? _instance;
  static GetAuthorsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsTimedOutMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsTimedOut';

  @override
  final MappableFields<GetAuthorsTimedOut> fields = const {};

  static GetAuthorsTimedOut _instantiate(DecodingData data) {
    return GetAuthorsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsTimedOutMappable {
  @override
  String toString() {
    return GetAuthorsTimedOutMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsTimedOut,
    );
  }
}

class GetAuthorsForbiddenMapper extends ClassMapperBase<GetAuthorsForbidden> {
  GetAuthorsForbiddenMapper._();

  static GetAuthorsForbiddenMapper? _instance;
  static GetAuthorsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsForbiddenMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsForbidden';

  @override
  final MappableFields<GetAuthorsForbidden> fields = const {};

  static GetAuthorsForbidden _instantiate(DecodingData data) {
    return GetAuthorsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsForbiddenMappable {
  @override
  String toString() {
    return GetAuthorsForbiddenMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsForbidden,
    );
  }
}

class GetAuthorsCursorNotFoundMapper
    extends ClassMapperBase<GetAuthorsCursorNotFound> {
  GetAuthorsCursorNotFoundMapper._();

  static GetAuthorsCursorNotFoundMapper? _instance;
  static GetAuthorsCursorNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetAuthorsCursorNotFoundMapper._(),
      );
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsCursorNotFound';

  @override
  final MappableFields<GetAuthorsCursorNotFound> fields = const {};

  static GetAuthorsCursorNotFound _instantiate(DecodingData data) {
    return GetAuthorsCursorNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsCursorNotFoundMappable {
  @override
  String toString() {
    return GetAuthorsCursorNotFoundMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsCursorNotFound,
    );
  }
}

class GetAuthorsRejectedMapper extends ClassMapperBase<GetAuthorsRejected> {
  GetAuthorsRejectedMapper._();

  static GetAuthorsRejectedMapper? _instance;
  static GetAuthorsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsRejectedMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsRejected';

  static Option<String> _$message(GetAuthorsRejected v) => v.message;
  static const Field<GetAuthorsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<GetAuthorsRejected> fields = const {
    #message: _f$message,
  };

  static GetAuthorsRejected _instantiate(DecodingData data) {
    return GetAuthorsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsRejectedMappable {
  @override
  String toString() {
    return GetAuthorsRejectedMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsRejected,
    );
  }
}

class GetAuthorsMalformedRowMapper
    extends ClassMapperBase<GetAuthorsMalformedRow> {
  GetAuthorsMalformedRowMapper._();

  static GetAuthorsMalformedRowMapper? _instance;
  static GetAuthorsMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsMalformedRowMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsMalformedRow';

  static MappingFailure _$failure(GetAuthorsMalformedRow v) => v.failure;
  static const Field<GetAuthorsMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<GetAuthorsMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static GetAuthorsMalformedRow _instantiate(DecodingData data) {
    return GetAuthorsMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsMalformedRowMappable {
  @override
  String toString() {
    return GetAuthorsMalformedRowMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsMalformedRow,
    );
  }
}

class GetAuthorsRateLimitedMapper
    extends ClassMapperBase<GetAuthorsRateLimited> {
  GetAuthorsRateLimitedMapper._();

  static GetAuthorsRateLimitedMapper? _instance;
  static GetAuthorsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsRateLimitedMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsRateLimited';

  @override
  final MappableFields<GetAuthorsRateLimited> fields = const {};

  static GetAuthorsRateLimited _instantiate(DecodingData data) {
    return GetAuthorsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsRateLimitedMappable {
  @override
  String toString() {
    return GetAuthorsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsRateLimited,
    );
  }
}

class GetAuthorsServerErrorMapper
    extends ClassMapperBase<GetAuthorsServerError> {
  GetAuthorsServerErrorMapper._();

  static GetAuthorsServerErrorMapper? _instance;
  static GetAuthorsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsServerErrorMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsServerError';

  static int _$statusCode(GetAuthorsServerError v) => v.statusCode;
  static const Field<GetAuthorsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<GetAuthorsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetAuthorsServerError _instantiate(DecodingData data) {
    return GetAuthorsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsServerErrorMappable {
  @override
  String toString() {
    return GetAuthorsServerErrorMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsServerError,
    );
  }
}

class GetAuthorsUnexpectedMapper extends ClassMapperBase<GetAuthorsUnexpected> {
  GetAuthorsUnexpectedMapper._();

  static GetAuthorsUnexpectedMapper? _instance;
  static GetAuthorsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = GetAuthorsUnexpectedMapper._());
      GetAuthorsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetAuthorsUnexpected';

  static Object _$error(GetAuthorsUnexpected v) => v.error;
  static const Field<GetAuthorsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetAuthorsUnexpected v) => v.stackTrace;
  static const Field<GetAuthorsUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<GetAuthorsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetAuthorsUnexpected _instantiate(DecodingData data) {
    return GetAuthorsUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetAuthorsUnexpectedMappable {
  @override
  String toString() {
    return GetAuthorsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as GetAuthorsUnexpected,
    );
  }
}

