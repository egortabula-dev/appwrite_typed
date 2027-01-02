// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_products_exception.dart';

class UpdateProductsExceptionMapper
    extends ClassMapperBase<UpdateProductsException> {
  UpdateProductsExceptionMapper._();

  static UpdateProductsExceptionMapper? _instance;
  static UpdateProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsExceptionMapper._(),
      );
      UpdateProductsNoConnectionMapper.ensureInitialized();
      UpdateProductsTimedOutMapper.ensureInitialized();
      UpdateProductsNothingToUpdateMapper.ensureInitialized();
      UpdateProductsInvalidOperatorMapper.ensureInitialized();
      UpdateProductsInvalidValueMapper.ensureInitialized();
      UpdateProductsUniqueViolationMapper.ensureInitialized();
      UpdateProductsConflictMapper.ensureInitialized();
      UpdateProductsForbiddenMapper.ensureInitialized();
      UpdateProductsRejectedMapper.ensureInitialized();
      UpdateProductsRateLimitedMapper.ensureInitialized();
      UpdateProductsServerErrorMapper.ensureInitialized();
      UpdateProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsException';

  @override
  final MappableFields<UpdateProductsException> fields = const {};

  static UpdateProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsExceptionMappable {}

class UpdateProductsNoConnectionMapper
    extends ClassMapperBase<UpdateProductsNoConnection> {
  UpdateProductsNoConnectionMapper._();

  static UpdateProductsNoConnectionMapper? _instance;
  static UpdateProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsNoConnectionMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsNoConnection';

  @override
  final MappableFields<UpdateProductsNoConnection> fields = const {};

  static UpdateProductsNoConnection _instantiate(DecodingData data) {
    return UpdateProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsNoConnectionMappable {
  @override
  String toString() {
    return UpdateProductsNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsNoConnection,
    );
  }
}

class UpdateProductsTimedOutMapper
    extends ClassMapperBase<UpdateProductsTimedOut> {
  UpdateProductsTimedOutMapper._();

  static UpdateProductsTimedOutMapper? _instance;
  static UpdateProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductsTimedOutMapper._());
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsTimedOut';

  @override
  final MappableFields<UpdateProductsTimedOut> fields = const {};

  static UpdateProductsTimedOut _instantiate(DecodingData data) {
    return UpdateProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsTimedOutMappable {
  @override
  String toString() {
    return UpdateProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsTimedOut,
    );
  }
}

class UpdateProductsNothingToUpdateMapper
    extends ClassMapperBase<UpdateProductsNothingToUpdate> {
  UpdateProductsNothingToUpdateMapper._();

  static UpdateProductsNothingToUpdateMapper? _instance;
  static UpdateProductsNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsNothingToUpdateMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsNothingToUpdate';

  @override
  final MappableFields<UpdateProductsNothingToUpdate> fields = const {};

  static UpdateProductsNothingToUpdate _instantiate(DecodingData data) {
    return UpdateProductsNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateProductsNothingToUpdateMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductsNothingToUpdate);
  }
}

class UpdateProductsInvalidOperatorMapper
    extends ClassMapperBase<UpdateProductsInvalidOperator> {
  UpdateProductsInvalidOperatorMapper._();

  static UpdateProductsInvalidOperatorMapper? _instance;
  static UpdateProductsInvalidOperatorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsInvalidOperatorMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsInvalidOperator';

  static OperatorProblem _$problem(UpdateProductsInvalidOperator v) =>
      v.problem;
  static const Field<UpdateProductsInvalidOperator, OperatorProblem>
  _f$problem = Field('problem', _$problem);

  @override
  final MappableFields<UpdateProductsInvalidOperator> fields = const {
    #problem: _f$problem,
  };

  static UpdateProductsInvalidOperator _instantiate(DecodingData data) {
    return UpdateProductsInvalidOperator(data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsInvalidOperatorMappable {
  @override
  String toString() {
    return UpdateProductsInvalidOperatorMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductsInvalidOperator);
  }
}

class UpdateProductsInvalidValueMapper
    extends ClassMapperBase<UpdateProductsInvalidValue> {
  UpdateProductsInvalidValueMapper._();

  static UpdateProductsInvalidValueMapper? _instance;
  static UpdateProductsInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsInvalidValueMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsInvalidValue';

  static String _$column(UpdateProductsInvalidValue v) => v.column;
  static const Field<UpdateProductsInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdateProductsInvalidValue v) => v.problem;
  static const Field<UpdateProductsInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpdateProductsInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdateProductsInvalidValue _instantiate(DecodingData data) {
    return UpdateProductsInvalidValue(
      data.dec(_f$column),
      data.dec(_f$problem),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsInvalidValueMappable {
  @override
  String toString() {
    return UpdateProductsInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsInvalidValue,
    );
  }
}

class UpdateProductsUniqueViolationMapper
    extends ClassMapperBase<UpdateProductsUniqueViolation> {
  UpdateProductsUniqueViolationMapper._();

  static UpdateProductsUniqueViolationMapper? _instance;
  static UpdateProductsUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsUniqueViolationMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsUniqueViolation';

  @override
  final MappableFields<UpdateProductsUniqueViolation> fields = const {};

  static UpdateProductsUniqueViolation _instantiate(DecodingData data) {
    return UpdateProductsUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsUniqueViolationMappable {
  @override
  String toString() {
    return UpdateProductsUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductsUniqueViolation);
  }
}

class UpdateProductsConflictMapper
    extends ClassMapperBase<UpdateProductsConflict> {
  UpdateProductsConflictMapper._();

  static UpdateProductsConflictMapper? _instance;
  static UpdateProductsConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductsConflictMapper._());
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsConflict';

  @override
  final MappableFields<UpdateProductsConflict> fields = const {};

  static UpdateProductsConflict _instantiate(DecodingData data) {
    return UpdateProductsConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsConflictMappable {
  @override
  String toString() {
    return UpdateProductsConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsConflict,
    );
  }
}

class UpdateProductsForbiddenMapper
    extends ClassMapperBase<UpdateProductsForbidden> {
  UpdateProductsForbiddenMapper._();

  static UpdateProductsForbiddenMapper? _instance;
  static UpdateProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsForbiddenMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsForbidden';

  @override
  final MappableFields<UpdateProductsForbidden> fields = const {};

  static UpdateProductsForbidden _instantiate(DecodingData data) {
    return UpdateProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsForbiddenMappable {
  @override
  String toString() {
    return UpdateProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsForbidden,
    );
  }
}

class UpdateProductsRejectedMapper
    extends ClassMapperBase<UpdateProductsRejected> {
  UpdateProductsRejectedMapper._();

  static UpdateProductsRejectedMapper? _instance;
  static UpdateProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductsRejectedMapper._());
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsRejected';

  static Option<String> _$message(UpdateProductsRejected v) => v.message;
  static const Field<UpdateProductsRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateProductsRejected> fields = const {
    #message: _f$message,
  };

  static UpdateProductsRejected _instantiate(DecodingData data) {
    return UpdateProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsRejectedMappable {
  @override
  String toString() {
    return UpdateProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsRejected,
    );
  }
}

class UpdateProductsRateLimitedMapper
    extends ClassMapperBase<UpdateProductsRateLimited> {
  UpdateProductsRateLimitedMapper._();

  static UpdateProductsRateLimitedMapper? _instance;
  static UpdateProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsRateLimitedMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsRateLimited';

  @override
  final MappableFields<UpdateProductsRateLimited> fields = const {};

  static UpdateProductsRateLimited _instantiate(DecodingData data) {
    return UpdateProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsRateLimitedMappable {
  @override
  String toString() {
    return UpdateProductsRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsRateLimited,
    );
  }
}

class UpdateProductsServerErrorMapper
    extends ClassMapperBase<UpdateProductsServerError> {
  UpdateProductsServerErrorMapper._();

  static UpdateProductsServerErrorMapper? _instance;
  static UpdateProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsServerErrorMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsServerError';

  static int _$statusCode(UpdateProductsServerError v) => v.statusCode;
  static const Field<UpdateProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateProductsServerError _instantiate(DecodingData data) {
    return UpdateProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsServerErrorMappable {
  @override
  String toString() {
    return UpdateProductsServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsServerError,
    );
  }
}

class UpdateProductsUnexpectedMapper
    extends ClassMapperBase<UpdateProductsUnexpected> {
  UpdateProductsUnexpectedMapper._();

  static UpdateProductsUnexpectedMapper? _instance;
  static UpdateProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductsUnexpectedMapper._(),
      );
      UpdateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductsUnexpected';

  static Object _$error(UpdateProductsUnexpected v) => v.error;
  static const Field<UpdateProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateProductsUnexpected v) => v.stackTrace;
  static const Field<UpdateProductsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<UpdateProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateProductsUnexpected _instantiate(DecodingData data) {
    return UpdateProductsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductsUnexpectedMappable {
  @override
  String toString() {
    return UpdateProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductsUnexpected,
    );
  }
}

