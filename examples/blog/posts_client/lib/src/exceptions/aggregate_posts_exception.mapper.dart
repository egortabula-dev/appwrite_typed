// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'aggregate_posts_exception.dart';

class AggregatePostsExceptionMapper
    extends ClassMapperBase<AggregatePostsException> {
  AggregatePostsExceptionMapper._();

  static AggregatePostsExceptionMapper? _instance;
  static AggregatePostsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsExceptionMapper._(),
      );
      AggregatePostsNoConnectionMapper.ensureInitialized();
      AggregatePostsTimedOutMapper.ensureInitialized();
      AggregatePostsForbiddenMapper.ensureInitialized();
      AggregatePostsRejectedMapper.ensureInitialized();
      AggregatePostsMalformedRowMapper.ensureInitialized();
      AggregatePostsRateLimitedMapper.ensureInitialized();
      AggregatePostsServerErrorMapper.ensureInitialized();
      AggregatePostsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsException';

  @override
  final MappableFields<AggregatePostsException> fields = const {};

  static AggregatePostsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('AggregatePostsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsExceptionMappable {}

class AggregatePostsNoConnectionMapper
    extends ClassMapperBase<AggregatePostsNoConnection> {
  AggregatePostsNoConnectionMapper._();

  static AggregatePostsNoConnectionMapper? _instance;
  static AggregatePostsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsNoConnectionMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsNoConnection';

  @override
  final MappableFields<AggregatePostsNoConnection> fields = const {};

  static AggregatePostsNoConnection _instantiate(DecodingData data) {
    return AggregatePostsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsNoConnectionMappable {
  @override
  String toString() {
    return AggregatePostsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsNoConnection,
    );
  }
}

class AggregatePostsTimedOutMapper
    extends ClassMapperBase<AggregatePostsTimedOut> {
  AggregatePostsTimedOutMapper._();

  static AggregatePostsTimedOutMapper? _instance;
  static AggregatePostsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AggregatePostsTimedOutMapper._());
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsTimedOut';

  @override
  final MappableFields<AggregatePostsTimedOut> fields = const {};

  static AggregatePostsTimedOut _instantiate(DecodingData data) {
    return AggregatePostsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsTimedOutMappable {
  @override
  String toString() {
    return AggregatePostsTimedOutMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsTimedOut,
    );
  }
}

class AggregatePostsForbiddenMapper
    extends ClassMapperBase<AggregatePostsForbidden> {
  AggregatePostsForbiddenMapper._();

  static AggregatePostsForbiddenMapper? _instance;
  static AggregatePostsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsForbiddenMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsForbidden';

  @override
  final MappableFields<AggregatePostsForbidden> fields = const {};

  static AggregatePostsForbidden _instantiate(DecodingData data) {
    return AggregatePostsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsForbiddenMappable {
  @override
  String toString() {
    return AggregatePostsForbiddenMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsForbidden,
    );
  }
}

class AggregatePostsRejectedMapper
    extends ClassMapperBase<AggregatePostsRejected> {
  AggregatePostsRejectedMapper._();

  static AggregatePostsRejectedMapper? _instance;
  static AggregatePostsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AggregatePostsRejectedMapper._());
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsRejected';

  static Option<String> _$message(AggregatePostsRejected v) => v.message;
  static const Field<AggregatePostsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<AggregatePostsRejected> fields = const {
    #message: _f$message,
  };

  static AggregatePostsRejected _instantiate(DecodingData data) {
    return AggregatePostsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsRejectedMappable {
  @override
  String toString() {
    return AggregatePostsRejectedMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsRejected,
    );
  }
}

class AggregatePostsMalformedRowMapper
    extends ClassMapperBase<AggregatePostsMalformedRow> {
  AggregatePostsMalformedRowMapper._();

  static AggregatePostsMalformedRowMapper? _instance;
  static AggregatePostsMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsMalformedRowMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsMalformedRow';

  static MappingFailure _$failure(AggregatePostsMalformedRow v) => v.failure;
  static const Field<AggregatePostsMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<AggregatePostsMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static AggregatePostsMalformedRow _instantiate(DecodingData data) {
    return AggregatePostsMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsMalformedRowMappable {
  @override
  String toString() {
    return AggregatePostsMalformedRowMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsMalformedRow,
    );
  }
}

class AggregatePostsRateLimitedMapper
    extends ClassMapperBase<AggregatePostsRateLimited> {
  AggregatePostsRateLimitedMapper._();

  static AggregatePostsRateLimitedMapper? _instance;
  static AggregatePostsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsRateLimitedMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsRateLimited';

  @override
  final MappableFields<AggregatePostsRateLimited> fields = const {};

  static AggregatePostsRateLimited _instantiate(DecodingData data) {
    return AggregatePostsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsRateLimitedMappable {
  @override
  String toString() {
    return AggregatePostsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsRateLimited,
    );
  }
}

class AggregatePostsServerErrorMapper
    extends ClassMapperBase<AggregatePostsServerError> {
  AggregatePostsServerErrorMapper._();

  static AggregatePostsServerErrorMapper? _instance;
  static AggregatePostsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsServerErrorMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsServerError';

  static int _$statusCode(AggregatePostsServerError v) => v.statusCode;
  static const Field<AggregatePostsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<AggregatePostsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static AggregatePostsServerError _instantiate(DecodingData data) {
    return AggregatePostsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsServerErrorMappable {
  @override
  String toString() {
    return AggregatePostsServerErrorMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsServerError,
    );
  }
}

class AggregatePostsUnexpectedMapper
    extends ClassMapperBase<AggregatePostsUnexpected> {
  AggregatePostsUnexpectedMapper._();

  static AggregatePostsUnexpectedMapper? _instance;
  static AggregatePostsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregatePostsUnexpectedMapper._(),
      );
      AggregatePostsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregatePostsUnexpected';

  static Object _$error(AggregatePostsUnexpected v) => v.error;
  static const Field<AggregatePostsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(AggregatePostsUnexpected v) => v.stackTrace;
  static const Field<AggregatePostsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<AggregatePostsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static AggregatePostsUnexpected _instantiate(DecodingData data) {
    return AggregatePostsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregatePostsUnexpectedMappable {
  @override
  String toString() {
    return AggregatePostsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as AggregatePostsUnexpected,
    );
  }
}

