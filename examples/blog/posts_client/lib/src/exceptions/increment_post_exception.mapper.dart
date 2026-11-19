// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'increment_post_exception.dart';

class IncrementPostExceptionMapper
    extends ClassMapperBase<IncrementPostException> {
  IncrementPostExceptionMapper._();

  static IncrementPostExceptionMapper? _instance;
  static IncrementPostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IncrementPostExceptionMapper._());
      IncrementPostNoConnectionMapper.ensureInitialized();
      IncrementPostTimedOutMapper.ensureInitialized();
      IncrementPostNotFoundMapper.ensureInitialized();
      IncrementPostLimitReachedMapper.ensureInitialized();
      IncrementPostForbiddenMapper.ensureInitialized();
      IncrementPostRejectedMapper.ensureInitialized();
      IncrementPostMalformedRowMapper.ensureInitialized();
      IncrementPostRateLimitedMapper.ensureInitialized();
      IncrementPostServerErrorMapper.ensureInitialized();
      IncrementPostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostException';

  @override
  final MappableFields<IncrementPostException> fields = const {};

  static IncrementPostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('IncrementPostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostExceptionMappable {}

class IncrementPostNoConnectionMapper
    extends ClassMapperBase<IncrementPostNoConnection> {
  IncrementPostNoConnectionMapper._();

  static IncrementPostNoConnectionMapper? _instance;
  static IncrementPostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostNoConnectionMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostNoConnection';

  @override
  final MappableFields<IncrementPostNoConnection> fields = const {};

  static IncrementPostNoConnection _instantiate(DecodingData data) {
    return IncrementPostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostNoConnectionMappable {
  @override
  String toString() {
    return IncrementPostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as IncrementPostNoConnection,
    );
  }
}

class IncrementPostTimedOutMapper
    extends ClassMapperBase<IncrementPostTimedOut> {
  IncrementPostTimedOutMapper._();

  static IncrementPostTimedOutMapper? _instance;
  static IncrementPostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IncrementPostTimedOutMapper._());
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostTimedOut';

  @override
  final MappableFields<IncrementPostTimedOut> fields = const {};

  static IncrementPostTimedOut _instantiate(DecodingData data) {
    return IncrementPostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostTimedOutMappable {
  @override
  String toString() {
    return IncrementPostTimedOutMapper.ensureInitialized().stringifyValue(
      this as IncrementPostTimedOut,
    );
  }
}

class IncrementPostNotFoundMapper
    extends ClassMapperBase<IncrementPostNotFound> {
  IncrementPostNotFoundMapper._();

  static IncrementPostNotFoundMapper? _instance;
  static IncrementPostNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IncrementPostNotFoundMapper._());
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostNotFound';

  @override
  final MappableFields<IncrementPostNotFound> fields = const {};

  static IncrementPostNotFound _instantiate(DecodingData data) {
    return IncrementPostNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostNotFoundMappable {
  @override
  String toString() {
    return IncrementPostNotFoundMapper.ensureInitialized().stringifyValue(
      this as IncrementPostNotFound,
    );
  }
}

class IncrementPostLimitReachedMapper
    extends ClassMapperBase<IncrementPostLimitReached> {
  IncrementPostLimitReachedMapper._();

  static IncrementPostLimitReachedMapper? _instance;
  static IncrementPostLimitReachedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostLimitReachedMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostLimitReached';

  @override
  final MappableFields<IncrementPostLimitReached> fields = const {};

  static IncrementPostLimitReached _instantiate(DecodingData data) {
    return IncrementPostLimitReached();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostLimitReachedMappable {
  @override
  String toString() {
    return IncrementPostLimitReachedMapper.ensureInitialized().stringifyValue(
      this as IncrementPostLimitReached,
    );
  }
}

class IncrementPostForbiddenMapper
    extends ClassMapperBase<IncrementPostForbidden> {
  IncrementPostForbiddenMapper._();

  static IncrementPostForbiddenMapper? _instance;
  static IncrementPostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IncrementPostForbiddenMapper._());
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostForbidden';

  @override
  final MappableFields<IncrementPostForbidden> fields = const {};

  static IncrementPostForbidden _instantiate(DecodingData data) {
    return IncrementPostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostForbiddenMappable {
  @override
  String toString() {
    return IncrementPostForbiddenMapper.ensureInitialized().stringifyValue(
      this as IncrementPostForbidden,
    );
  }
}

class IncrementPostRejectedMapper
    extends ClassMapperBase<IncrementPostRejected> {
  IncrementPostRejectedMapper._();

  static IncrementPostRejectedMapper? _instance;
  static IncrementPostRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IncrementPostRejectedMapper._());
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostRejected';

  static Option<String> _$message(IncrementPostRejected v) => v.message;
  static const Field<IncrementPostRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<IncrementPostRejected> fields = const {
    #message: _f$message,
  };

  static IncrementPostRejected _instantiate(DecodingData data) {
    return IncrementPostRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostRejectedMappable {
  @override
  String toString() {
    return IncrementPostRejectedMapper.ensureInitialized().stringifyValue(
      this as IncrementPostRejected,
    );
  }
}

class IncrementPostMalformedRowMapper
    extends ClassMapperBase<IncrementPostMalformedRow> {
  IncrementPostMalformedRowMapper._();

  static IncrementPostMalformedRowMapper? _instance;
  static IncrementPostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostMalformedRowMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostMalformedRow';

  static MappingFailure _$failure(IncrementPostMalformedRow v) => v.failure;
  static const Field<IncrementPostMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<IncrementPostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static IncrementPostMalformedRow _instantiate(DecodingData data) {
    return IncrementPostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostMalformedRowMappable {
  @override
  String toString() {
    return IncrementPostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as IncrementPostMalformedRow,
    );
  }
}

class IncrementPostRateLimitedMapper
    extends ClassMapperBase<IncrementPostRateLimited> {
  IncrementPostRateLimitedMapper._();

  static IncrementPostRateLimitedMapper? _instance;
  static IncrementPostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostRateLimitedMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostRateLimited';

  @override
  final MappableFields<IncrementPostRateLimited> fields = const {};

  static IncrementPostRateLimited _instantiate(DecodingData data) {
    return IncrementPostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostRateLimitedMappable {
  @override
  String toString() {
    return IncrementPostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as IncrementPostRateLimited,
    );
  }
}

class IncrementPostServerErrorMapper
    extends ClassMapperBase<IncrementPostServerError> {
  IncrementPostServerErrorMapper._();

  static IncrementPostServerErrorMapper? _instance;
  static IncrementPostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostServerErrorMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostServerError';

  static int _$statusCode(IncrementPostServerError v) => v.statusCode;
  static const Field<IncrementPostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<IncrementPostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static IncrementPostServerError _instantiate(DecodingData data) {
    return IncrementPostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostServerErrorMappable {
  @override
  String toString() {
    return IncrementPostServerErrorMapper.ensureInitialized().stringifyValue(
      this as IncrementPostServerError,
    );
  }
}

class IncrementPostUnexpectedMapper
    extends ClassMapperBase<IncrementPostUnexpected> {
  IncrementPostUnexpectedMapper._();

  static IncrementPostUnexpectedMapper? _instance;
  static IncrementPostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementPostUnexpectedMapper._(),
      );
      IncrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementPostUnexpected';

  static Object _$error(IncrementPostUnexpected v) => v.error;
  static const Field<IncrementPostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(IncrementPostUnexpected v) => v.stackTrace;
  static const Field<IncrementPostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<IncrementPostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static IncrementPostUnexpected _instantiate(DecodingData data) {
    return IncrementPostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementPostUnexpectedMappable {
  @override
  String toString() {
    return IncrementPostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as IncrementPostUnexpected,
    );
  }
}

