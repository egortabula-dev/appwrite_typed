// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'decrement_post_exception.dart';

class DecrementPostExceptionMapper
    extends ClassMapperBase<DecrementPostException> {
  DecrementPostExceptionMapper._();

  static DecrementPostExceptionMapper? _instance;
  static DecrementPostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DecrementPostExceptionMapper._());
      DecrementPostNoConnectionMapper.ensureInitialized();
      DecrementPostTimedOutMapper.ensureInitialized();
      DecrementPostNotFoundMapper.ensureInitialized();
      DecrementPostLimitReachedMapper.ensureInitialized();
      DecrementPostForbiddenMapper.ensureInitialized();
      DecrementPostRejectedMapper.ensureInitialized();
      DecrementPostMalformedRowMapper.ensureInitialized();
      DecrementPostRateLimitedMapper.ensureInitialized();
      DecrementPostServerErrorMapper.ensureInitialized();
      DecrementPostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostException';

  @override
  final MappableFields<DecrementPostException> fields = const {};

  static DecrementPostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DecrementPostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostExceptionMappable {}

class DecrementPostNoConnectionMapper
    extends ClassMapperBase<DecrementPostNoConnection> {
  DecrementPostNoConnectionMapper._();

  static DecrementPostNoConnectionMapper? _instance;
  static DecrementPostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostNoConnectionMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostNoConnection';

  @override
  final MappableFields<DecrementPostNoConnection> fields = const {};

  static DecrementPostNoConnection _instantiate(DecodingData data) {
    return DecrementPostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostNoConnectionMappable {
  @override
  String toString() {
    return DecrementPostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DecrementPostNoConnection,
    );
  }
}

class DecrementPostTimedOutMapper
    extends ClassMapperBase<DecrementPostTimedOut> {
  DecrementPostTimedOutMapper._();

  static DecrementPostTimedOutMapper? _instance;
  static DecrementPostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DecrementPostTimedOutMapper._());
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostTimedOut';

  @override
  final MappableFields<DecrementPostTimedOut> fields = const {};

  static DecrementPostTimedOut _instantiate(DecodingData data) {
    return DecrementPostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostTimedOutMappable {
  @override
  String toString() {
    return DecrementPostTimedOutMapper.ensureInitialized().stringifyValue(
      this as DecrementPostTimedOut,
    );
  }
}

class DecrementPostNotFoundMapper
    extends ClassMapperBase<DecrementPostNotFound> {
  DecrementPostNotFoundMapper._();

  static DecrementPostNotFoundMapper? _instance;
  static DecrementPostNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DecrementPostNotFoundMapper._());
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostNotFound';

  @override
  final MappableFields<DecrementPostNotFound> fields = const {};

  static DecrementPostNotFound _instantiate(DecodingData data) {
    return DecrementPostNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostNotFoundMappable {
  @override
  String toString() {
    return DecrementPostNotFoundMapper.ensureInitialized().stringifyValue(
      this as DecrementPostNotFound,
    );
  }
}

class DecrementPostLimitReachedMapper
    extends ClassMapperBase<DecrementPostLimitReached> {
  DecrementPostLimitReachedMapper._();

  static DecrementPostLimitReachedMapper? _instance;
  static DecrementPostLimitReachedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostLimitReachedMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostLimitReached';

  @override
  final MappableFields<DecrementPostLimitReached> fields = const {};

  static DecrementPostLimitReached _instantiate(DecodingData data) {
    return DecrementPostLimitReached();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostLimitReachedMappable {
  @override
  String toString() {
    return DecrementPostLimitReachedMapper.ensureInitialized().stringifyValue(
      this as DecrementPostLimitReached,
    );
  }
}

class DecrementPostForbiddenMapper
    extends ClassMapperBase<DecrementPostForbidden> {
  DecrementPostForbiddenMapper._();

  static DecrementPostForbiddenMapper? _instance;
  static DecrementPostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DecrementPostForbiddenMapper._());
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostForbidden';

  @override
  final MappableFields<DecrementPostForbidden> fields = const {};

  static DecrementPostForbidden _instantiate(DecodingData data) {
    return DecrementPostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostForbiddenMappable {
  @override
  String toString() {
    return DecrementPostForbiddenMapper.ensureInitialized().stringifyValue(
      this as DecrementPostForbidden,
    );
  }
}

class DecrementPostRejectedMapper
    extends ClassMapperBase<DecrementPostRejected> {
  DecrementPostRejectedMapper._();

  static DecrementPostRejectedMapper? _instance;
  static DecrementPostRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DecrementPostRejectedMapper._());
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostRejected';

  static Option<String> _$message(DecrementPostRejected v) => v.message;
  static const Field<DecrementPostRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<DecrementPostRejected> fields = const {
    #message: _f$message,
  };

  static DecrementPostRejected _instantiate(DecodingData data) {
    return DecrementPostRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostRejectedMappable {
  @override
  String toString() {
    return DecrementPostRejectedMapper.ensureInitialized().stringifyValue(
      this as DecrementPostRejected,
    );
  }
}

class DecrementPostMalformedRowMapper
    extends ClassMapperBase<DecrementPostMalformedRow> {
  DecrementPostMalformedRowMapper._();

  static DecrementPostMalformedRowMapper? _instance;
  static DecrementPostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostMalformedRowMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostMalformedRow';

  static MappingFailure _$failure(DecrementPostMalformedRow v) => v.failure;
  static const Field<DecrementPostMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<DecrementPostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static DecrementPostMalformedRow _instantiate(DecodingData data) {
    return DecrementPostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostMalformedRowMappable {
  @override
  String toString() {
    return DecrementPostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as DecrementPostMalformedRow,
    );
  }
}

class DecrementPostRateLimitedMapper
    extends ClassMapperBase<DecrementPostRateLimited> {
  DecrementPostRateLimitedMapper._();

  static DecrementPostRateLimitedMapper? _instance;
  static DecrementPostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostRateLimitedMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostRateLimited';

  @override
  final MappableFields<DecrementPostRateLimited> fields = const {};

  static DecrementPostRateLimited _instantiate(DecodingData data) {
    return DecrementPostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostRateLimitedMappable {
  @override
  String toString() {
    return DecrementPostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DecrementPostRateLimited,
    );
  }
}

class DecrementPostServerErrorMapper
    extends ClassMapperBase<DecrementPostServerError> {
  DecrementPostServerErrorMapper._();

  static DecrementPostServerErrorMapper? _instance;
  static DecrementPostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostServerErrorMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostServerError';

  static int _$statusCode(DecrementPostServerError v) => v.statusCode;
  static const Field<DecrementPostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DecrementPostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DecrementPostServerError _instantiate(DecodingData data) {
    return DecrementPostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostServerErrorMappable {
  @override
  String toString() {
    return DecrementPostServerErrorMapper.ensureInitialized().stringifyValue(
      this as DecrementPostServerError,
    );
  }
}

class DecrementPostUnexpectedMapper
    extends ClassMapperBase<DecrementPostUnexpected> {
  DecrementPostUnexpectedMapper._();

  static DecrementPostUnexpectedMapper? _instance;
  static DecrementPostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DecrementPostUnexpectedMapper._(),
      );
      DecrementPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DecrementPostUnexpected';

  static Object _$error(DecrementPostUnexpected v) => v.error;
  static const Field<DecrementPostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DecrementPostUnexpected v) => v.stackTrace;
  static const Field<DecrementPostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DecrementPostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DecrementPostUnexpected _instantiate(DecodingData data) {
    return DecrementPostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DecrementPostUnexpectedMappable {
  @override
  String toString() {
    return DecrementPostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DecrementPostUnexpected,
    );
  }
}

