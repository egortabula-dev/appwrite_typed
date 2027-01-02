// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'upsert_post_exception.dart';

class UpsertPostExceptionMapper extends ClassMapperBase<UpsertPostException> {
  UpsertPostExceptionMapper._();

  static UpsertPostExceptionMapper? _instance;
  static UpsertPostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostExceptionMapper._());
      UpsertPostNoConnectionMapper.ensureInitialized();
      UpsertPostTimedOutMapper.ensureInitialized();
      UpsertPostInvalidOperatorMapper.ensureInitialized();
      UpsertPostInvalidValueMapper.ensureInitialized();
      UpsertPostUniqueViolationMapper.ensureInitialized();
      UpsertPostForbiddenMapper.ensureInitialized();
      UpsertPostRejectedMapper.ensureInitialized();
      UpsertPostMalformedRowMapper.ensureInitialized();
      UpsertPostRateLimitedMapper.ensureInitialized();
      UpsertPostServerErrorMapper.ensureInitialized();
      UpsertPostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostException';

  @override
  final MappableFields<UpsertPostException> fields = const {};

  static UpsertPostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpsertPostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostExceptionMappable {}

class UpsertPostNoConnectionMapper
    extends ClassMapperBase<UpsertPostNoConnection> {
  UpsertPostNoConnectionMapper._();

  static UpsertPostNoConnectionMapper? _instance;
  static UpsertPostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostNoConnectionMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostNoConnection';

  @override
  final MappableFields<UpsertPostNoConnection> fields = const {};

  static UpsertPostNoConnection _instantiate(DecodingData data) {
    return UpsertPostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostNoConnectionMappable {
  @override
  String toString() {
    return UpsertPostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpsertPostNoConnection,
    );
  }
}

class UpsertPostTimedOutMapper extends ClassMapperBase<UpsertPostTimedOut> {
  UpsertPostTimedOutMapper._();

  static UpsertPostTimedOutMapper? _instance;
  static UpsertPostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostTimedOutMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostTimedOut';

  @override
  final MappableFields<UpsertPostTimedOut> fields = const {};

  static UpsertPostTimedOut _instantiate(DecodingData data) {
    return UpsertPostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostTimedOutMappable {
  @override
  String toString() {
    return UpsertPostTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpsertPostTimedOut,
    );
  }
}

class UpsertPostInvalidOperatorMapper
    extends ClassMapperBase<UpsertPostInvalidOperator> {
  UpsertPostInvalidOperatorMapper._();

  static UpsertPostInvalidOperatorMapper? _instance;
  static UpsertPostInvalidOperatorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertPostInvalidOperatorMapper._(),
      );
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostInvalidOperator';

  static OperatorProblem _$problem(UpsertPostInvalidOperator v) => v.problem;
  static const Field<UpsertPostInvalidOperator, OperatorProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpsertPostInvalidOperator> fields = const {
    #problem: _f$problem,
  };

  static UpsertPostInvalidOperator _instantiate(DecodingData data) {
    return UpsertPostInvalidOperator(data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostInvalidOperatorMappable {
  @override
  String toString() {
    return UpsertPostInvalidOperatorMapper.ensureInitialized().stringifyValue(
      this as UpsertPostInvalidOperator,
    );
  }
}

class UpsertPostInvalidValueMapper
    extends ClassMapperBase<UpsertPostInvalidValue> {
  UpsertPostInvalidValueMapper._();

  static UpsertPostInvalidValueMapper? _instance;
  static UpsertPostInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostInvalidValueMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostInvalidValue';

  static String _$column(UpsertPostInvalidValue v) => v.column;
  static const Field<UpsertPostInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpsertPostInvalidValue v) => v.problem;
  static const Field<UpsertPostInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<UpsertPostInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpsertPostInvalidValue _instantiate(DecodingData data) {
    return UpsertPostInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostInvalidValueMappable {
  @override
  String toString() {
    return UpsertPostInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpsertPostInvalidValue,
    );
  }
}

class UpsertPostUniqueViolationMapper
    extends ClassMapperBase<UpsertPostUniqueViolation> {
  UpsertPostUniqueViolationMapper._();

  static UpsertPostUniqueViolationMapper? _instance;
  static UpsertPostUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpsertPostUniqueViolationMapper._(),
      );
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostUniqueViolation';

  @override
  final MappableFields<UpsertPostUniqueViolation> fields = const {};

  static UpsertPostUniqueViolation _instantiate(DecodingData data) {
    return UpsertPostUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostUniqueViolationMappable {
  @override
  String toString() {
    return UpsertPostUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpsertPostUniqueViolation,
    );
  }
}

class UpsertPostForbiddenMapper extends ClassMapperBase<UpsertPostForbidden> {
  UpsertPostForbiddenMapper._();

  static UpsertPostForbiddenMapper? _instance;
  static UpsertPostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostForbiddenMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostForbidden';

  @override
  final MappableFields<UpsertPostForbidden> fields = const {};

  static UpsertPostForbidden _instantiate(DecodingData data) {
    return UpsertPostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostForbiddenMappable {
  @override
  String toString() {
    return UpsertPostForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpsertPostForbidden,
    );
  }
}

class UpsertPostRejectedMapper extends ClassMapperBase<UpsertPostRejected> {
  UpsertPostRejectedMapper._();

  static UpsertPostRejectedMapper? _instance;
  static UpsertPostRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostRejectedMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostRejected';

  static Option<String> _$message(UpsertPostRejected v) => v.message;
  static const Field<UpsertPostRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpsertPostRejected> fields = const {
    #message: _f$message,
  };

  static UpsertPostRejected _instantiate(DecodingData data) {
    return UpsertPostRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostRejectedMappable {
  @override
  String toString() {
    return UpsertPostRejectedMapper.ensureInitialized().stringifyValue(
      this as UpsertPostRejected,
    );
  }
}

class UpsertPostMalformedRowMapper
    extends ClassMapperBase<UpsertPostMalformedRow> {
  UpsertPostMalformedRowMapper._();

  static UpsertPostMalformedRowMapper? _instance;
  static UpsertPostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostMalformedRowMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostMalformedRow';

  static MappingFailure _$failure(UpsertPostMalformedRow v) => v.failure;
  static const Field<UpsertPostMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<UpsertPostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpsertPostMalformedRow _instantiate(DecodingData data) {
    return UpsertPostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostMalformedRowMappable {
  @override
  String toString() {
    return UpsertPostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpsertPostMalformedRow,
    );
  }
}

class UpsertPostRateLimitedMapper
    extends ClassMapperBase<UpsertPostRateLimited> {
  UpsertPostRateLimitedMapper._();

  static UpsertPostRateLimitedMapper? _instance;
  static UpsertPostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostRateLimitedMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostRateLimited';

  @override
  final MappableFields<UpsertPostRateLimited> fields = const {};

  static UpsertPostRateLimited _instantiate(DecodingData data) {
    return UpsertPostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostRateLimitedMappable {
  @override
  String toString() {
    return UpsertPostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpsertPostRateLimited,
    );
  }
}

class UpsertPostServerErrorMapper
    extends ClassMapperBase<UpsertPostServerError> {
  UpsertPostServerErrorMapper._();

  static UpsertPostServerErrorMapper? _instance;
  static UpsertPostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostServerErrorMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostServerError';

  static int _$statusCode(UpsertPostServerError v) => v.statusCode;
  static const Field<UpsertPostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpsertPostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpsertPostServerError _instantiate(DecodingData data) {
    return UpsertPostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostServerErrorMappable {
  @override
  String toString() {
    return UpsertPostServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpsertPostServerError,
    );
  }
}

class UpsertPostUnexpectedMapper extends ClassMapperBase<UpsertPostUnexpected> {
  UpsertPostUnexpectedMapper._();

  static UpsertPostUnexpectedMapper? _instance;
  static UpsertPostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpsertPostUnexpectedMapper._());
      UpsertPostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpsertPostUnexpected';

  static Object _$error(UpsertPostUnexpected v) => v.error;
  static const Field<UpsertPostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpsertPostUnexpected v) => v.stackTrace;
  static const Field<UpsertPostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpsertPostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpsertPostUnexpected _instantiate(DecodingData data) {
    return UpsertPostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpsertPostUnexpectedMappable {
  @override
  String toString() {
    return UpsertPostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpsertPostUnexpected,
    );
  }
}

