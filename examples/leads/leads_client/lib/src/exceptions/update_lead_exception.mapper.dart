// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_lead_exception.dart';

class UpdateLeadExceptionMapper extends ClassMapperBase<UpdateLeadException> {
  UpdateLeadExceptionMapper._();

  static UpdateLeadExceptionMapper? _instance;
  static UpdateLeadExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadExceptionMapper._());
      UpdateLeadNoConnectionMapper.ensureInitialized();
      UpdateLeadTimedOutMapper.ensureInitialized();
      UpdateLeadNothingToUpdateMapper.ensureInitialized();
      UpdateLeadNotFoundMapper.ensureInitialized();
      UpdateLeadUniqueViolationMapper.ensureInitialized();
      UpdateLeadConflictMapper.ensureInitialized();
      UpdateLeadForbiddenMapper.ensureInitialized();
      UpdateLeadRejectedMapper.ensureInitialized();
      UpdateLeadMalformedRowMapper.ensureInitialized();
      UpdateLeadRateLimitedMapper.ensureInitialized();
      UpdateLeadServerErrorMapper.ensureInitialized();
      UpdateLeadUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadException';

  @override
  final MappableFields<UpdateLeadException> fields = const {};

  static UpdateLeadException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateLeadException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadExceptionMappable {}

class UpdateLeadNoConnectionMapper
    extends ClassMapperBase<UpdateLeadNoConnection> {
  UpdateLeadNoConnectionMapper._();

  static UpdateLeadNoConnectionMapper? _instance;
  static UpdateLeadNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadNoConnectionMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadNoConnection';

  @override
  final MappableFields<UpdateLeadNoConnection> fields = const {};

  static UpdateLeadNoConnection _instantiate(DecodingData data) {
    return UpdateLeadNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadNoConnectionMappable {
  @override
  String toString() {
    return UpdateLeadNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadNoConnection,
    );
  }
}

class UpdateLeadTimedOutMapper extends ClassMapperBase<UpdateLeadTimedOut> {
  UpdateLeadTimedOutMapper._();

  static UpdateLeadTimedOutMapper? _instance;
  static UpdateLeadTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadTimedOutMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadTimedOut';

  @override
  final MappableFields<UpdateLeadTimedOut> fields = const {};

  static UpdateLeadTimedOut _instantiate(DecodingData data) {
    return UpdateLeadTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadTimedOutMappable {
  @override
  String toString() {
    return UpdateLeadTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadTimedOut,
    );
  }
}

class UpdateLeadNothingToUpdateMapper
    extends ClassMapperBase<UpdateLeadNothingToUpdate> {
  UpdateLeadNothingToUpdateMapper._();

  static UpdateLeadNothingToUpdateMapper? _instance;
  static UpdateLeadNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateLeadNothingToUpdateMapper._(),
      );
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadNothingToUpdate';

  @override
  final MappableFields<UpdateLeadNothingToUpdate> fields = const {};

  static UpdateLeadNothingToUpdate _instantiate(DecodingData data) {
    return UpdateLeadNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateLeadNothingToUpdateMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadNothingToUpdate,
    );
  }
}

class UpdateLeadNotFoundMapper extends ClassMapperBase<UpdateLeadNotFound> {
  UpdateLeadNotFoundMapper._();

  static UpdateLeadNotFoundMapper? _instance;
  static UpdateLeadNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadNotFoundMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadNotFound';

  @override
  final MappableFields<UpdateLeadNotFound> fields = const {};

  static UpdateLeadNotFound _instantiate(DecodingData data) {
    return UpdateLeadNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadNotFoundMappable {
  @override
  String toString() {
    return UpdateLeadNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadNotFound,
    );
  }
}

class UpdateLeadUniqueViolationMapper
    extends ClassMapperBase<UpdateLeadUniqueViolation> {
  UpdateLeadUniqueViolationMapper._();

  static UpdateLeadUniqueViolationMapper? _instance;
  static UpdateLeadUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateLeadUniqueViolationMapper._(),
      );
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadUniqueViolation';

  @override
  final MappableFields<UpdateLeadUniqueViolation> fields = const {};

  static UpdateLeadUniqueViolation _instantiate(DecodingData data) {
    return UpdateLeadUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadUniqueViolationMappable {
  @override
  String toString() {
    return UpdateLeadUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadUniqueViolation,
    );
  }
}

class UpdateLeadConflictMapper extends ClassMapperBase<UpdateLeadConflict> {
  UpdateLeadConflictMapper._();

  static UpdateLeadConflictMapper? _instance;
  static UpdateLeadConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadConflictMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadConflict';

  @override
  final MappableFields<UpdateLeadConflict> fields = const {};

  static UpdateLeadConflict _instantiate(DecodingData data) {
    return UpdateLeadConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadConflictMappable {
  @override
  String toString() {
    return UpdateLeadConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadConflict,
    );
  }
}

class UpdateLeadForbiddenMapper extends ClassMapperBase<UpdateLeadForbidden> {
  UpdateLeadForbiddenMapper._();

  static UpdateLeadForbiddenMapper? _instance;
  static UpdateLeadForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadForbiddenMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadForbidden';

  @override
  final MappableFields<UpdateLeadForbidden> fields = const {};

  static UpdateLeadForbidden _instantiate(DecodingData data) {
    return UpdateLeadForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadForbiddenMappable {
  @override
  String toString() {
    return UpdateLeadForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadForbidden,
    );
  }
}

class UpdateLeadRejectedMapper extends ClassMapperBase<UpdateLeadRejected> {
  UpdateLeadRejectedMapper._();

  static UpdateLeadRejectedMapper? _instance;
  static UpdateLeadRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadRejectedMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadRejected';

  static Option<String> _$message(UpdateLeadRejected v) => v.message;
  static const Field<UpdateLeadRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateLeadRejected> fields = const {
    #message: _f$message,
  };

  static UpdateLeadRejected _instantiate(DecodingData data) {
    return UpdateLeadRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadRejectedMappable {
  @override
  String toString() {
    return UpdateLeadRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadRejected,
    );
  }
}

class UpdateLeadMalformedRowMapper
    extends ClassMapperBase<UpdateLeadMalformedRow> {
  UpdateLeadMalformedRowMapper._();

  static UpdateLeadMalformedRowMapper? _instance;
  static UpdateLeadMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadMalformedRowMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadMalformedRow';

  static MappingFailure _$failure(UpdateLeadMalformedRow v) => v.failure;
  static const Field<UpdateLeadMalformedRow, MappingFailure> _f$failure = Field(
    'failure',
    _$failure,
  );

  @override
  final MappableFields<UpdateLeadMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdateLeadMalformedRow _instantiate(DecodingData data) {
    return UpdateLeadMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadMalformedRowMappable {
  @override
  String toString() {
    return UpdateLeadMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadMalformedRow,
    );
  }
}

class UpdateLeadRateLimitedMapper
    extends ClassMapperBase<UpdateLeadRateLimited> {
  UpdateLeadRateLimitedMapper._();

  static UpdateLeadRateLimitedMapper? _instance;
  static UpdateLeadRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadRateLimitedMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadRateLimited';

  @override
  final MappableFields<UpdateLeadRateLimited> fields = const {};

  static UpdateLeadRateLimited _instantiate(DecodingData data) {
    return UpdateLeadRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadRateLimitedMappable {
  @override
  String toString() {
    return UpdateLeadRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadRateLimited,
    );
  }
}

class UpdateLeadServerErrorMapper
    extends ClassMapperBase<UpdateLeadServerError> {
  UpdateLeadServerErrorMapper._();

  static UpdateLeadServerErrorMapper? _instance;
  static UpdateLeadServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadServerErrorMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadServerError';

  static int _$statusCode(UpdateLeadServerError v) => v.statusCode;
  static const Field<UpdateLeadServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateLeadServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateLeadServerError _instantiate(DecodingData data) {
    return UpdateLeadServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadServerErrorMappable {
  @override
  String toString() {
    return UpdateLeadServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadServerError,
    );
  }
}

class UpdateLeadUnexpectedMapper extends ClassMapperBase<UpdateLeadUnexpected> {
  UpdateLeadUnexpectedMapper._();

  static UpdateLeadUnexpectedMapper? _instance;
  static UpdateLeadUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateLeadUnexpectedMapper._());
      UpdateLeadExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateLeadUnexpected';

  static Object _$error(UpdateLeadUnexpected v) => v.error;
  static const Field<UpdateLeadUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateLeadUnexpected v) => v.stackTrace;
  static const Field<UpdateLeadUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdateLeadUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateLeadUnexpected _instantiate(DecodingData data) {
    return UpdateLeadUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateLeadUnexpectedMappable {
  @override
  String toString() {
    return UpdateLeadUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateLeadUnexpected,
    );
  }
}

