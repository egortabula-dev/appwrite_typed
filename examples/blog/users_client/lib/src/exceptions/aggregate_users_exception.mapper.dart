// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'aggregate_users_exception.dart';

class AggregateUsersExceptionMapper
    extends ClassMapperBase<AggregateUsersException> {
  AggregateUsersExceptionMapper._();

  static AggregateUsersExceptionMapper? _instance;
  static AggregateUsersExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersExceptionMapper._(),
      );
      AggregateUsersNoConnectionMapper.ensureInitialized();
      AggregateUsersTimedOutMapper.ensureInitialized();
      AggregateUsersForbiddenMapper.ensureInitialized();
      AggregateUsersRejectedMapper.ensureInitialized();
      AggregateUsersMalformedRowMapper.ensureInitialized();
      AggregateUsersRateLimitedMapper.ensureInitialized();
      AggregateUsersServerErrorMapper.ensureInitialized();
      AggregateUsersUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersException';

  @override
  final MappableFields<AggregateUsersException> fields = const {};

  static AggregateUsersException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('AggregateUsersException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersExceptionMappable {}

class AggregateUsersNoConnectionMapper
    extends ClassMapperBase<AggregateUsersNoConnection> {
  AggregateUsersNoConnectionMapper._();

  static AggregateUsersNoConnectionMapper? _instance;
  static AggregateUsersNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersNoConnectionMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersNoConnection';

  @override
  final MappableFields<AggregateUsersNoConnection> fields = const {};

  static AggregateUsersNoConnection _instantiate(DecodingData data) {
    return AggregateUsersNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersNoConnectionMappable {
  @override
  String toString() {
    return AggregateUsersNoConnectionMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersNoConnection,
    );
  }
}

class AggregateUsersTimedOutMapper
    extends ClassMapperBase<AggregateUsersTimedOut> {
  AggregateUsersTimedOutMapper._();

  static AggregateUsersTimedOutMapper? _instance;
  static AggregateUsersTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AggregateUsersTimedOutMapper._());
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersTimedOut';

  @override
  final MappableFields<AggregateUsersTimedOut> fields = const {};

  static AggregateUsersTimedOut _instantiate(DecodingData data) {
    return AggregateUsersTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersTimedOutMappable {
  @override
  String toString() {
    return AggregateUsersTimedOutMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersTimedOut,
    );
  }
}

class AggregateUsersForbiddenMapper
    extends ClassMapperBase<AggregateUsersForbidden> {
  AggregateUsersForbiddenMapper._();

  static AggregateUsersForbiddenMapper? _instance;
  static AggregateUsersForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersForbiddenMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersForbidden';

  @override
  final MappableFields<AggregateUsersForbidden> fields = const {};

  static AggregateUsersForbidden _instantiate(DecodingData data) {
    return AggregateUsersForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersForbiddenMappable {
  @override
  String toString() {
    return AggregateUsersForbiddenMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersForbidden,
    );
  }
}

class AggregateUsersRejectedMapper
    extends ClassMapperBase<AggregateUsersRejected> {
  AggregateUsersRejectedMapper._();

  static AggregateUsersRejectedMapper? _instance;
  static AggregateUsersRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AggregateUsersRejectedMapper._());
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersRejected';

  static Option<String> _$message(AggregateUsersRejected v) => v.message;
  static const Field<AggregateUsersRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<AggregateUsersRejected> fields = const {
    #message: _f$message,
  };

  static AggregateUsersRejected _instantiate(DecodingData data) {
    return AggregateUsersRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersRejectedMappable {
  @override
  String toString() {
    return AggregateUsersRejectedMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersRejected,
    );
  }
}

class AggregateUsersMalformedRowMapper
    extends ClassMapperBase<AggregateUsersMalformedRow> {
  AggregateUsersMalformedRowMapper._();

  static AggregateUsersMalformedRowMapper? _instance;
  static AggregateUsersMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersMalformedRowMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersMalformedRow';

  static MappingFailure _$failure(AggregateUsersMalformedRow v) => v.failure;
  static const Field<AggregateUsersMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<AggregateUsersMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static AggregateUsersMalformedRow _instantiate(DecodingData data) {
    return AggregateUsersMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersMalformedRowMappable {
  @override
  String toString() {
    return AggregateUsersMalformedRowMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersMalformedRow,
    );
  }
}

class AggregateUsersRateLimitedMapper
    extends ClassMapperBase<AggregateUsersRateLimited> {
  AggregateUsersRateLimitedMapper._();

  static AggregateUsersRateLimitedMapper? _instance;
  static AggregateUsersRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersRateLimitedMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersRateLimited';

  @override
  final MappableFields<AggregateUsersRateLimited> fields = const {};

  static AggregateUsersRateLimited _instantiate(DecodingData data) {
    return AggregateUsersRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersRateLimitedMappable {
  @override
  String toString() {
    return AggregateUsersRateLimitedMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersRateLimited,
    );
  }
}

class AggregateUsersServerErrorMapper
    extends ClassMapperBase<AggregateUsersServerError> {
  AggregateUsersServerErrorMapper._();

  static AggregateUsersServerErrorMapper? _instance;
  static AggregateUsersServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersServerErrorMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersServerError';

  static int _$statusCode(AggregateUsersServerError v) => v.statusCode;
  static const Field<AggregateUsersServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<AggregateUsersServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static AggregateUsersServerError _instantiate(DecodingData data) {
    return AggregateUsersServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersServerErrorMappable {
  @override
  String toString() {
    return AggregateUsersServerErrorMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersServerError,
    );
  }
}

class AggregateUsersUnexpectedMapper
    extends ClassMapperBase<AggregateUsersUnexpected> {
  AggregateUsersUnexpectedMapper._();

  static AggregateUsersUnexpectedMapper? _instance;
  static AggregateUsersUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateUsersUnexpectedMapper._(),
      );
      AggregateUsersExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateUsersUnexpected';

  static Object _$error(AggregateUsersUnexpected v) => v.error;
  static const Field<AggregateUsersUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(AggregateUsersUnexpected v) => v.stackTrace;
  static const Field<AggregateUsersUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<AggregateUsersUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static AggregateUsersUnexpected _instantiate(DecodingData data) {
    return AggregateUsersUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateUsersUnexpectedMappable {
  @override
  String toString() {
    return AggregateUsersUnexpectedMapper.ensureInitialized().stringifyValue(
      this as AggregateUsersUnexpected,
    );
  }
}

