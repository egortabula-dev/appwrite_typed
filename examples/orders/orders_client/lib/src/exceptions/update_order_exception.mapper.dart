// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_order_exception.dart';

class UpdateOrderExceptionMapper extends ClassMapperBase<UpdateOrderException> {
  UpdateOrderExceptionMapper._();

  static UpdateOrderExceptionMapper? _instance;
  static UpdateOrderExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderExceptionMapper._());
      UpdateOrderNoConnectionMapper.ensureInitialized();
      UpdateOrderTimedOutMapper.ensureInitialized();
      UpdateOrderNothingToUpdateMapper.ensureInitialized();
      UpdateOrderInvalidValueMapper.ensureInitialized();
      UpdateOrderNotFoundMapper.ensureInitialized();
      UpdateOrderUniqueViolationMapper.ensureInitialized();
      UpdateOrderConflictMapper.ensureInitialized();
      UpdateOrderForbiddenMapper.ensureInitialized();
      UpdateOrderRejectedMapper.ensureInitialized();
      UpdateOrderMalformedRowMapper.ensureInitialized();
      UpdateOrderRateLimitedMapper.ensureInitialized();
      UpdateOrderServerErrorMapper.ensureInitialized();
      UpdateOrderUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderException';

  @override
  final MappableFields<UpdateOrderException> fields = const {};

  static UpdateOrderException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateOrderException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderExceptionMappable {}

class UpdateOrderNoConnectionMapper
    extends ClassMapperBase<UpdateOrderNoConnection> {
  UpdateOrderNoConnectionMapper._();

  static UpdateOrderNoConnectionMapper? _instance;
  static UpdateOrderNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateOrderNoConnectionMapper._(),
      );
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderNoConnection';

  @override
  final MappableFields<UpdateOrderNoConnection> fields = const {};

  static UpdateOrderNoConnection _instantiate(DecodingData data) {
    return UpdateOrderNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderNoConnectionMappable {
  @override
  String toString() {
    return UpdateOrderNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderNoConnection,
    );
  }
}

class UpdateOrderTimedOutMapper extends ClassMapperBase<UpdateOrderTimedOut> {
  UpdateOrderTimedOutMapper._();

  static UpdateOrderTimedOutMapper? _instance;
  static UpdateOrderTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderTimedOutMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderTimedOut';

  @override
  final MappableFields<UpdateOrderTimedOut> fields = const {};

  static UpdateOrderTimedOut _instantiate(DecodingData data) {
    return UpdateOrderTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderTimedOutMappable {
  @override
  String toString() {
    return UpdateOrderTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderTimedOut,
    );
  }
}

class UpdateOrderNothingToUpdateMapper
    extends ClassMapperBase<UpdateOrderNothingToUpdate> {
  UpdateOrderNothingToUpdateMapper._();

  static UpdateOrderNothingToUpdateMapper? _instance;
  static UpdateOrderNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateOrderNothingToUpdateMapper._(),
      );
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderNothingToUpdate';

  @override
  final MappableFields<UpdateOrderNothingToUpdate> fields = const {};

  static UpdateOrderNothingToUpdate _instantiate(DecodingData data) {
    return UpdateOrderNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateOrderNothingToUpdateMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderNothingToUpdate,
    );
  }
}

class UpdateOrderInvalidValueMapper
    extends ClassMapperBase<UpdateOrderInvalidValue> {
  UpdateOrderInvalidValueMapper._();

  static UpdateOrderInvalidValueMapper? _instance;
  static UpdateOrderInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateOrderInvalidValueMapper._(),
      );
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderInvalidValue';

  static String _$column(UpdateOrderInvalidValue v) => v.column;
  static const Field<UpdateOrderInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdateOrderInvalidValue v) => v.problem;
  static const Field<UpdateOrderInvalidValue, ValueProblem> _f$problem = Field(
    'problem',
    _$problem,
  );

  @override
  final MappableFields<UpdateOrderInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdateOrderInvalidValue _instantiate(DecodingData data) {
    return UpdateOrderInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderInvalidValueMappable {
  @override
  String toString() {
    return UpdateOrderInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderInvalidValue,
    );
  }
}

class UpdateOrderNotFoundMapper extends ClassMapperBase<UpdateOrderNotFound> {
  UpdateOrderNotFoundMapper._();

  static UpdateOrderNotFoundMapper? _instance;
  static UpdateOrderNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderNotFoundMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderNotFound';

  @override
  final MappableFields<UpdateOrderNotFound> fields = const {};

  static UpdateOrderNotFound _instantiate(DecodingData data) {
    return UpdateOrderNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderNotFoundMappable {
  @override
  String toString() {
    return UpdateOrderNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderNotFound,
    );
  }
}

class UpdateOrderUniqueViolationMapper
    extends ClassMapperBase<UpdateOrderUniqueViolation> {
  UpdateOrderUniqueViolationMapper._();

  static UpdateOrderUniqueViolationMapper? _instance;
  static UpdateOrderUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateOrderUniqueViolationMapper._(),
      );
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderUniqueViolation';

  @override
  final MappableFields<UpdateOrderUniqueViolation> fields = const {};

  static UpdateOrderUniqueViolation _instantiate(DecodingData data) {
    return UpdateOrderUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderUniqueViolationMappable {
  @override
  String toString() {
    return UpdateOrderUniqueViolationMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderUniqueViolation,
    );
  }
}

class UpdateOrderConflictMapper extends ClassMapperBase<UpdateOrderConflict> {
  UpdateOrderConflictMapper._();

  static UpdateOrderConflictMapper? _instance;
  static UpdateOrderConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderConflictMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderConflict';

  @override
  final MappableFields<UpdateOrderConflict> fields = const {};

  static UpdateOrderConflict _instantiate(DecodingData data) {
    return UpdateOrderConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderConflictMappable {
  @override
  String toString() {
    return UpdateOrderConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderConflict,
    );
  }
}

class UpdateOrderForbiddenMapper extends ClassMapperBase<UpdateOrderForbidden> {
  UpdateOrderForbiddenMapper._();

  static UpdateOrderForbiddenMapper? _instance;
  static UpdateOrderForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderForbiddenMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderForbidden';

  @override
  final MappableFields<UpdateOrderForbidden> fields = const {};

  static UpdateOrderForbidden _instantiate(DecodingData data) {
    return UpdateOrderForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderForbiddenMappable {
  @override
  String toString() {
    return UpdateOrderForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderForbidden,
    );
  }
}

class UpdateOrderRejectedMapper extends ClassMapperBase<UpdateOrderRejected> {
  UpdateOrderRejectedMapper._();

  static UpdateOrderRejectedMapper? _instance;
  static UpdateOrderRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderRejectedMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderRejected';

  static Option<String> _$message(UpdateOrderRejected v) => v.message;
  static const Field<UpdateOrderRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateOrderRejected> fields = const {
    #message: _f$message,
  };

  static UpdateOrderRejected _instantiate(DecodingData data) {
    return UpdateOrderRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderRejectedMappable {
  @override
  String toString() {
    return UpdateOrderRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderRejected,
    );
  }
}

class UpdateOrderMalformedRowMapper
    extends ClassMapperBase<UpdateOrderMalformedRow> {
  UpdateOrderMalformedRowMapper._();

  static UpdateOrderMalformedRowMapper? _instance;
  static UpdateOrderMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateOrderMalformedRowMapper._(),
      );
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderMalformedRow';

  static MappingFailure _$failure(UpdateOrderMalformedRow v) => v.failure;
  static const Field<UpdateOrderMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<UpdateOrderMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdateOrderMalformedRow _instantiate(DecodingData data) {
    return UpdateOrderMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderMalformedRowMappable {
  @override
  String toString() {
    return UpdateOrderMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderMalformedRow,
    );
  }
}

class UpdateOrderRateLimitedMapper
    extends ClassMapperBase<UpdateOrderRateLimited> {
  UpdateOrderRateLimitedMapper._();

  static UpdateOrderRateLimitedMapper? _instance;
  static UpdateOrderRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderRateLimitedMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderRateLimited';

  @override
  final MappableFields<UpdateOrderRateLimited> fields = const {};

  static UpdateOrderRateLimited _instantiate(DecodingData data) {
    return UpdateOrderRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderRateLimitedMappable {
  @override
  String toString() {
    return UpdateOrderRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderRateLimited,
    );
  }
}

class UpdateOrderServerErrorMapper
    extends ClassMapperBase<UpdateOrderServerError> {
  UpdateOrderServerErrorMapper._();

  static UpdateOrderServerErrorMapper? _instance;
  static UpdateOrderServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderServerErrorMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderServerError';

  static int _$statusCode(UpdateOrderServerError v) => v.statusCode;
  static const Field<UpdateOrderServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateOrderServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateOrderServerError _instantiate(DecodingData data) {
    return UpdateOrderServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderServerErrorMappable {
  @override
  String toString() {
    return UpdateOrderServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderServerError,
    );
  }
}

class UpdateOrderUnexpectedMapper
    extends ClassMapperBase<UpdateOrderUnexpected> {
  UpdateOrderUnexpectedMapper._();

  static UpdateOrderUnexpectedMapper? _instance;
  static UpdateOrderUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateOrderUnexpectedMapper._());
      UpdateOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateOrderUnexpected';

  static Object _$error(UpdateOrderUnexpected v) => v.error;
  static const Field<UpdateOrderUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateOrderUnexpected v) => v.stackTrace;
  static const Field<UpdateOrderUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdateOrderUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateOrderUnexpected _instantiate(DecodingData data) {
    return UpdateOrderUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateOrderUnexpectedMappable {
  @override
  String toString() {
    return UpdateOrderUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateOrderUnexpected,
    );
  }
}

