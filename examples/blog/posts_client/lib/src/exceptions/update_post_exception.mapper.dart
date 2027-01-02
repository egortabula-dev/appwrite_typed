// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_post_exception.dart';

class UpdatePostExceptionMapper extends ClassMapperBase<UpdatePostException> {
  UpdatePostExceptionMapper._();

  static UpdatePostExceptionMapper? _instance;
  static UpdatePostExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostExceptionMapper._());
      UpdatePostNoConnectionMapper.ensureInitialized();
      UpdatePostTimedOutMapper.ensureInitialized();
      UpdatePostNothingToUpdateMapper.ensureInitialized();
      UpdatePostInvalidOperatorMapper.ensureInitialized();
      UpdatePostInvalidValueMapper.ensureInitialized();
      UpdatePostNotFoundMapper.ensureInitialized();
      UpdatePostUniqueViolationMapper.ensureInitialized();
      UpdatePostConflictMapper.ensureInitialized();
      UpdatePostForbiddenMapper.ensureInitialized();
      UpdatePostRejectedMapper.ensureInitialized();
      UpdatePostMalformedRowMapper.ensureInitialized();
      UpdatePostRateLimitedMapper.ensureInitialized();
      UpdatePostServerErrorMapper.ensureInitialized();
      UpdatePostUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostException';

  @override
  final MappableFields<UpdatePostException> fields = const {};

  static UpdatePostException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdatePostException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostExceptionMappable {}

class UpdatePostNoConnectionMapper
    extends ClassMapperBase<UpdatePostNoConnection> {
  UpdatePostNoConnectionMapper._();

  static UpdatePostNoConnectionMapper? _instance;
  static UpdatePostNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostNoConnectionMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostNoConnection';

  @override
  final MappableFields<UpdatePostNoConnection> fields = const {};

  static UpdatePostNoConnection _instantiate(DecodingData data) {
    return UpdatePostNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostNoConnectionMappable {
  @override
  String toString() {
    return UpdatePostNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdatePostNoConnection,
    );
  }
}

class UpdatePostTimedOutMapper extends ClassMapperBase<UpdatePostTimedOut> {
  UpdatePostTimedOutMapper._();

  static UpdatePostTimedOutMapper? _instance;
  static UpdatePostTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostTimedOutMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostTimedOut';

  @override
  final MappableFields<UpdatePostTimedOut> fields = const {};

  static UpdatePostTimedOut _instantiate(DecodingData data) {
    return UpdatePostTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostTimedOutMappable {
  @override
  String toString() {
    return UpdatePostTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdatePostTimedOut,
    );
  }
}

class UpdatePostNothingToUpdateMapper
    extends ClassMapperBase<UpdatePostNothingToUpdate> {
  UpdatePostNothingToUpdateMapper._();

  static UpdatePostNothingToUpdateMapper? _instance;
  static UpdatePostNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdatePostNothingToUpdateMapper._(),
      );
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostNothingToUpdate';

  @override
  final MappableFields<UpdatePostNothingToUpdate> fields = const {};

  static UpdatePostNothingToUpdate _instantiate(DecodingData data) {
    return UpdatePostNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostNothingToUpdateMappable {
  @override
  String toString() {
    return UpdatePostNothingToUpdateMapper.ensureInitialized().stringifyValue(
      this as UpdatePostNothingToUpdate,
    );
  }
}

class UpdatePostInvalidOperatorMapper
    extends ClassMapperBase<UpdatePostInvalidOperator> {
  UpdatePostInvalidOperatorMapper._();

  static UpdatePostInvalidOperatorMapper? _instance;
  static UpdatePostInvalidOperatorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdatePostInvalidOperatorMapper._(),
      );
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostInvalidOperator';

  static OperatorProblem _$problem(UpdatePostInvalidOperator v) => v.problem;
  static const Field<UpdatePostInvalidOperator, OperatorProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpdatePostInvalidOperator> fields = const {
    #problem: _f$problem,
  };

  static UpdatePostInvalidOperator _instantiate(DecodingData data) {
    return UpdatePostInvalidOperator(data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostInvalidOperatorMappable {
  @override
  String toString() {
    return UpdatePostInvalidOperatorMapper.ensureInitialized().stringifyValue(
      this as UpdatePostInvalidOperator,
    );
  }
}

class UpdatePostInvalidValueMapper
    extends ClassMapperBase<UpdatePostInvalidValue> {
  UpdatePostInvalidValueMapper._();

  static UpdatePostInvalidValueMapper? _instance;
  static UpdatePostInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostInvalidValueMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostInvalidValue';

  static String _$column(UpdatePostInvalidValue v) => v.column;
  static const Field<UpdatePostInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdatePostInvalidValue v) => v.problem;
  static const Field<UpdatePostInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<UpdatePostInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdatePostInvalidValue _instantiate(DecodingData data) {
    return UpdatePostInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostInvalidValueMappable {
  @override
  String toString() {
    return UpdatePostInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdatePostInvalidValue,
    );
  }
}

class UpdatePostNotFoundMapper extends ClassMapperBase<UpdatePostNotFound> {
  UpdatePostNotFoundMapper._();

  static UpdatePostNotFoundMapper? _instance;
  static UpdatePostNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostNotFoundMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostNotFound';

  @override
  final MappableFields<UpdatePostNotFound> fields = const {};

  static UpdatePostNotFound _instantiate(DecodingData data) {
    return UpdatePostNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostNotFoundMappable {
  @override
  String toString() {
    return UpdatePostNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdatePostNotFound,
    );
  }
}

class UpdatePostUniqueViolationMapper
    extends ClassMapperBase<UpdatePostUniqueViolation> {
  UpdatePostUniqueViolationMapper._();

  static UpdatePostUniqueViolationMapper? _instance;
  static UpdatePostUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdatePostUniqueViolationMapper._(),
      );
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostUniqueViolation';

  @override
  final MappableFields<UpdatePostUniqueViolation> fields = const {};

  static UpdatePostUniqueViolation _instantiate(DecodingData data) {
    return UpdatePostUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostUniqueViolationMappable {
  @override
  String toString() {
    return UpdatePostUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpdatePostUniqueViolation,
    );
  }
}

class UpdatePostConflictMapper extends ClassMapperBase<UpdatePostConflict> {
  UpdatePostConflictMapper._();

  static UpdatePostConflictMapper? _instance;
  static UpdatePostConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostConflictMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostConflict';

  @override
  final MappableFields<UpdatePostConflict> fields = const {};

  static UpdatePostConflict _instantiate(DecodingData data) {
    return UpdatePostConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostConflictMappable {
  @override
  String toString() {
    return UpdatePostConflictMapper.ensureInitialized().stringifyValue(
      this as UpdatePostConflict,
    );
  }
}

class UpdatePostForbiddenMapper extends ClassMapperBase<UpdatePostForbidden> {
  UpdatePostForbiddenMapper._();

  static UpdatePostForbiddenMapper? _instance;
  static UpdatePostForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostForbiddenMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostForbidden';

  @override
  final MappableFields<UpdatePostForbidden> fields = const {};

  static UpdatePostForbidden _instantiate(DecodingData data) {
    return UpdatePostForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostForbiddenMappable {
  @override
  String toString() {
    return UpdatePostForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdatePostForbidden,
    );
  }
}

class UpdatePostRejectedMapper extends ClassMapperBase<UpdatePostRejected> {
  UpdatePostRejectedMapper._();

  static UpdatePostRejectedMapper? _instance;
  static UpdatePostRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostRejectedMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostRejected';

  static Option<String> _$message(UpdatePostRejected v) => v.message;
  static const Field<UpdatePostRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdatePostRejected> fields = const {
    #message: _f$message,
  };

  static UpdatePostRejected _instantiate(DecodingData data) {
    return UpdatePostRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostRejectedMappable {
  @override
  String toString() {
    return UpdatePostRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdatePostRejected,
    );
  }
}

class UpdatePostMalformedRowMapper
    extends ClassMapperBase<UpdatePostMalformedRow> {
  UpdatePostMalformedRowMapper._();

  static UpdatePostMalformedRowMapper? _instance;
  static UpdatePostMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostMalformedRowMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostMalformedRow';

  static MappingFailure _$failure(UpdatePostMalformedRow v) => v.failure;
  static const Field<UpdatePostMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<UpdatePostMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdatePostMalformedRow _instantiate(DecodingData data) {
    return UpdatePostMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostMalformedRowMappable {
  @override
  String toString() {
    return UpdatePostMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdatePostMalformedRow,
    );
  }
}

class UpdatePostRateLimitedMapper
    extends ClassMapperBase<UpdatePostRateLimited> {
  UpdatePostRateLimitedMapper._();

  static UpdatePostRateLimitedMapper? _instance;
  static UpdatePostRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostRateLimitedMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostRateLimited';

  @override
  final MappableFields<UpdatePostRateLimited> fields = const {};

  static UpdatePostRateLimited _instantiate(DecodingData data) {
    return UpdatePostRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostRateLimitedMappable {
  @override
  String toString() {
    return UpdatePostRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdatePostRateLimited,
    );
  }
}

class UpdatePostServerErrorMapper
    extends ClassMapperBase<UpdatePostServerError> {
  UpdatePostServerErrorMapper._();

  static UpdatePostServerErrorMapper? _instance;
  static UpdatePostServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostServerErrorMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostServerError';

  static int _$statusCode(UpdatePostServerError v) => v.statusCode;
  static const Field<UpdatePostServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdatePostServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdatePostServerError _instantiate(DecodingData data) {
    return UpdatePostServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostServerErrorMappable {
  @override
  String toString() {
    return UpdatePostServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdatePostServerError,
    );
  }
}

class UpdatePostUnexpectedMapper extends ClassMapperBase<UpdatePostUnexpected> {
  UpdatePostUnexpectedMapper._();

  static UpdatePostUnexpectedMapper? _instance;
  static UpdatePostUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdatePostUnexpectedMapper._());
      UpdatePostExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdatePostUnexpected';

  static Object _$error(UpdatePostUnexpected v) => v.error;
  static const Field<UpdatePostUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdatePostUnexpected v) => v.stackTrace;
  static const Field<UpdatePostUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdatePostUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdatePostUnexpected _instantiate(DecodingData data) {
    return UpdatePostUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdatePostUnexpectedMappable {
  @override
  String toString() {
    return UpdatePostUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdatePostUnexpected,
    );
  }
}

