// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_store_exception.dart';

class UpdateStoreExceptionMapper extends ClassMapperBase<UpdateStoreException> {
  UpdateStoreExceptionMapper._();

  static UpdateStoreExceptionMapper? _instance;
  static UpdateStoreExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreExceptionMapper._());
      UpdateStoreNoConnectionMapper.ensureInitialized();
      UpdateStoreTimedOutMapper.ensureInitialized();
      UpdateStoreNothingToUpdateMapper.ensureInitialized();
      UpdateStoreInvalidValueMapper.ensureInitialized();
      UpdateStoreNotFoundMapper.ensureInitialized();
      UpdateStoreUniqueViolationMapper.ensureInitialized();
      UpdateStoreConflictMapper.ensureInitialized();
      UpdateStoreForbiddenMapper.ensureInitialized();
      UpdateStoreRejectedMapper.ensureInitialized();
      UpdateStoreMalformedRowMapper.ensureInitialized();
      UpdateStoreRateLimitedMapper.ensureInitialized();
      UpdateStoreServerErrorMapper.ensureInitialized();
      UpdateStoreUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreException';

  @override
  final MappableFields<UpdateStoreException> fields = const {};

  static UpdateStoreException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateStoreException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreExceptionMappable {}

class UpdateStoreNoConnectionMapper
    extends ClassMapperBase<UpdateStoreNoConnection> {
  UpdateStoreNoConnectionMapper._();

  static UpdateStoreNoConnectionMapper? _instance;
  static UpdateStoreNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateStoreNoConnectionMapper._(),
      );
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreNoConnection';

  @override
  final MappableFields<UpdateStoreNoConnection> fields = const {};

  static UpdateStoreNoConnection _instantiate(DecodingData data) {
    return UpdateStoreNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreNoConnectionMappable {
  @override
  String toString() {
    return UpdateStoreNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreNoConnection,
    );
  }
}

class UpdateStoreTimedOutMapper extends ClassMapperBase<UpdateStoreTimedOut> {
  UpdateStoreTimedOutMapper._();

  static UpdateStoreTimedOutMapper? _instance;
  static UpdateStoreTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreTimedOutMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreTimedOut';

  @override
  final MappableFields<UpdateStoreTimedOut> fields = const {};

  static UpdateStoreTimedOut _instantiate(DecodingData data) {
    return UpdateStoreTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreTimedOutMappable {
  @override
  String toString() {
    return UpdateStoreTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreTimedOut,
    );
  }
}

class UpdateStoreNothingToUpdateMapper
    extends ClassMapperBase<UpdateStoreNothingToUpdate> {
  UpdateStoreNothingToUpdateMapper._();

  static UpdateStoreNothingToUpdateMapper? _instance;
  static UpdateStoreNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateStoreNothingToUpdateMapper._(),
      );
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreNothingToUpdate';

  @override
  final MappableFields<UpdateStoreNothingToUpdate> fields = const {};

  static UpdateStoreNothingToUpdate _instantiate(DecodingData data) {
    return UpdateStoreNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateStoreNothingToUpdateMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreNothingToUpdate,
    );
  }
}

class UpdateStoreInvalidValueMapper
    extends ClassMapperBase<UpdateStoreInvalidValue> {
  UpdateStoreInvalidValueMapper._();

  static UpdateStoreInvalidValueMapper? _instance;
  static UpdateStoreInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateStoreInvalidValueMapper._(),
      );
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreInvalidValue';

  static String _$column(UpdateStoreInvalidValue v) => v.column;
  static const Field<UpdateStoreInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdateStoreInvalidValue v) => v.problem;
  static const Field<UpdateStoreInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<UpdateStoreInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdateStoreInvalidValue _instantiate(DecodingData data) {
    return UpdateStoreInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreInvalidValueMappable {
  @override
  String toString() {
    return UpdateStoreInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreInvalidValue,
    );
  }
}

class UpdateStoreNotFoundMapper extends ClassMapperBase<UpdateStoreNotFound> {
  UpdateStoreNotFoundMapper._();

  static UpdateStoreNotFoundMapper? _instance;
  static UpdateStoreNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreNotFoundMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreNotFound';

  @override
  final MappableFields<UpdateStoreNotFound> fields = const {};

  static UpdateStoreNotFound _instantiate(DecodingData data) {
    return UpdateStoreNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreNotFoundMappable {
  @override
  String toString() {
    return UpdateStoreNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreNotFound,
    );
  }
}

class UpdateStoreUniqueViolationMapper
    extends ClassMapperBase<UpdateStoreUniqueViolation> {
  UpdateStoreUniqueViolationMapper._();

  static UpdateStoreUniqueViolationMapper? _instance;
  static UpdateStoreUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateStoreUniqueViolationMapper._(),
      );
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreUniqueViolation';

  @override
  final MappableFields<UpdateStoreUniqueViolation> fields = const {};

  static UpdateStoreUniqueViolation _instantiate(DecodingData data) {
    return UpdateStoreUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreUniqueViolationMappable {
  @override
  String toString() {
    return UpdateStoreUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreUniqueViolation,
    );
  }
}

class UpdateStoreConflictMapper extends ClassMapperBase<UpdateStoreConflict> {
  UpdateStoreConflictMapper._();

  static UpdateStoreConflictMapper? _instance;
  static UpdateStoreConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreConflictMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreConflict';

  @override
  final MappableFields<UpdateStoreConflict> fields = const {};

  static UpdateStoreConflict _instantiate(DecodingData data) {
    return UpdateStoreConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreConflictMappable {
  @override
  String toString() {
    return UpdateStoreConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreConflict,
    );
  }
}

class UpdateStoreForbiddenMapper extends ClassMapperBase<UpdateStoreForbidden> {
  UpdateStoreForbiddenMapper._();

  static UpdateStoreForbiddenMapper? _instance;
  static UpdateStoreForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreForbiddenMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreForbidden';

  @override
  final MappableFields<UpdateStoreForbidden> fields = const {};

  static UpdateStoreForbidden _instantiate(DecodingData data) {
    return UpdateStoreForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreForbiddenMappable {
  @override
  String toString() {
    return UpdateStoreForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreForbidden,
    );
  }
}

class UpdateStoreRejectedMapper extends ClassMapperBase<UpdateStoreRejected> {
  UpdateStoreRejectedMapper._();

  static UpdateStoreRejectedMapper? _instance;
  static UpdateStoreRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreRejectedMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreRejected';

  static Option<String> _$message(UpdateStoreRejected v) => v.message;
  static const Field<UpdateStoreRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateStoreRejected> fields = const {
    #message: _f$message,
  };

  static UpdateStoreRejected _instantiate(DecodingData data) {
    return UpdateStoreRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreRejectedMappable {
  @override
  String toString() {
    return UpdateStoreRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreRejected,
    );
  }
}

class UpdateStoreMalformedRowMapper
    extends ClassMapperBase<UpdateStoreMalformedRow> {
  UpdateStoreMalformedRowMapper._();

  static UpdateStoreMalformedRowMapper? _instance;
  static UpdateStoreMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateStoreMalformedRowMapper._(),
      );
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreMalformedRow';

  static MappingFailure _$failure(UpdateStoreMalformedRow v) => v.failure;
  static const Field<UpdateStoreMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<UpdateStoreMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdateStoreMalformedRow _instantiate(DecodingData data) {
    return UpdateStoreMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreMalformedRowMappable {
  @override
  String toString() {
    return UpdateStoreMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreMalformedRow,
    );
  }
}

class UpdateStoreRateLimitedMapper
    extends ClassMapperBase<UpdateStoreRateLimited> {
  UpdateStoreRateLimitedMapper._();

  static UpdateStoreRateLimitedMapper? _instance;
  static UpdateStoreRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreRateLimitedMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreRateLimited';

  @override
  final MappableFields<UpdateStoreRateLimited> fields = const {};

  static UpdateStoreRateLimited _instantiate(DecodingData data) {
    return UpdateStoreRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreRateLimitedMappable {
  @override
  String toString() {
    return UpdateStoreRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreRateLimited,
    );
  }
}

class UpdateStoreServerErrorMapper
    extends ClassMapperBase<UpdateStoreServerError> {
  UpdateStoreServerErrorMapper._();

  static UpdateStoreServerErrorMapper? _instance;
  static UpdateStoreServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreServerErrorMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreServerError';

  static int _$statusCode(UpdateStoreServerError v) => v.statusCode;
  static const Field<UpdateStoreServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateStoreServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateStoreServerError _instantiate(DecodingData data) {
    return UpdateStoreServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreServerErrorMappable {
  @override
  String toString() {
    return UpdateStoreServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreServerError,
    );
  }
}

class UpdateStoreUnexpectedMapper
    extends ClassMapperBase<UpdateStoreUnexpected> {
  UpdateStoreUnexpectedMapper._();

  static UpdateStoreUnexpectedMapper? _instance;
  static UpdateStoreUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateStoreUnexpectedMapper._());
      UpdateStoreExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateStoreUnexpected';

  static Object _$error(UpdateStoreUnexpected v) => v.error;
  static const Field<UpdateStoreUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateStoreUnexpected v) => v.stackTrace;
  static const Field<UpdateStoreUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdateStoreUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateStoreUnexpected _instantiate(DecodingData data) {
    return UpdateStoreUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateStoreUnexpectedMappable {
  @override
  String toString() {
    return UpdateStoreUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateStoreUnexpected,
    );
  }
}

