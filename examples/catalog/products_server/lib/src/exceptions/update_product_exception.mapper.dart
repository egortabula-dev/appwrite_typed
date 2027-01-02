// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'update_product_exception.dart';

class UpdateProductExceptionMapper
    extends ClassMapperBase<UpdateProductException> {
  UpdateProductExceptionMapper._();

  static UpdateProductExceptionMapper? _instance;
  static UpdateProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductExceptionMapper._());
      UpdateProductNoConnectionMapper.ensureInitialized();
      UpdateProductTimedOutMapper.ensureInitialized();
      UpdateProductNothingToUpdateMapper.ensureInitialized();
      UpdateProductInvalidOperatorMapper.ensureInitialized();
      UpdateProductInvalidValueMapper.ensureInitialized();
      UpdateProductNotFoundMapper.ensureInitialized();
      UpdateProductUniqueViolationMapper.ensureInitialized();
      UpdateProductConflictMapper.ensureInitialized();
      UpdateProductForbiddenMapper.ensureInitialized();
      UpdateProductRejectedMapper.ensureInitialized();
      UpdateProductMalformedRowMapper.ensureInitialized();
      UpdateProductRateLimitedMapper.ensureInitialized();
      UpdateProductServerErrorMapper.ensureInitialized();
      UpdateProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductException';

  @override
  final MappableFields<UpdateProductException> fields = const {};

  static UpdateProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('UpdateProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductExceptionMappable {}

class UpdateProductNoConnectionMapper
    extends ClassMapperBase<UpdateProductNoConnection> {
  UpdateProductNoConnectionMapper._();

  static UpdateProductNoConnectionMapper? _instance;
  static UpdateProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductNoConnectionMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductNoConnection';

  @override
  final MappableFields<UpdateProductNoConnection> fields = const {};

  static UpdateProductNoConnection _instantiate(DecodingData data) {
    return UpdateProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductNoConnectionMappable {
  @override
  String toString() {
    return UpdateProductNoConnectionMapper.ensureInitialized().stringifyValue(
      this as UpdateProductNoConnection,
    );
  }
}

class UpdateProductTimedOutMapper
    extends ClassMapperBase<UpdateProductTimedOut> {
  UpdateProductTimedOutMapper._();

  static UpdateProductTimedOutMapper? _instance;
  static UpdateProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductTimedOutMapper._());
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductTimedOut';

  @override
  final MappableFields<UpdateProductTimedOut> fields = const {};

  static UpdateProductTimedOut _instantiate(DecodingData data) {
    return UpdateProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductTimedOutMappable {
  @override
  String toString() {
    return UpdateProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as UpdateProductTimedOut,
    );
  }
}

class UpdateProductNothingToUpdateMapper
    extends ClassMapperBase<UpdateProductNothingToUpdate> {
  UpdateProductNothingToUpdateMapper._();

  static UpdateProductNothingToUpdateMapper? _instance;
  static UpdateProductNothingToUpdateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductNothingToUpdateMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductNothingToUpdate';

  @override
  final MappableFields<UpdateProductNothingToUpdate> fields = const {};

  static UpdateProductNothingToUpdate _instantiate(DecodingData data) {
    return UpdateProductNothingToUpdate();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductNothingToUpdateMappable {
  @override
  String toString() {
    return UpdateProductNothingToUpdateMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductNothingToUpdate);
  }
}

class UpdateProductInvalidOperatorMapper
    extends ClassMapperBase<UpdateProductInvalidOperator> {
  UpdateProductInvalidOperatorMapper._();

  static UpdateProductInvalidOperatorMapper? _instance;
  static UpdateProductInvalidOperatorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductInvalidOperatorMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductInvalidOperator';

  static OperatorProblem _$problem(UpdateProductInvalidOperator v) => v.problem;
  static const Field<UpdateProductInvalidOperator, OperatorProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpdateProductInvalidOperator> fields = const {
    #problem: _f$problem,
  };

  static UpdateProductInvalidOperator _instantiate(DecodingData data) {
    return UpdateProductInvalidOperator(data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductInvalidOperatorMappable {
  @override
  String toString() {
    return UpdateProductInvalidOperatorMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductInvalidOperator);
  }
}

class UpdateProductInvalidValueMapper
    extends ClassMapperBase<UpdateProductInvalidValue> {
  UpdateProductInvalidValueMapper._();

  static UpdateProductInvalidValueMapper? _instance;
  static UpdateProductInvalidValueMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductInvalidValueMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductInvalidValue';

  static String _$column(UpdateProductInvalidValue v) => v.column;
  static const Field<UpdateProductInvalidValue, String> _f$column = Field(
    'column',
    _$column,
  );
  static ValueProblem _$problem(UpdateProductInvalidValue v) => v.problem;
  static const Field<UpdateProductInvalidValue, ValueProblem> _f$problem =
      Field('problem', _$problem);

  @override
  final MappableFields<UpdateProductInvalidValue> fields = const {
    #column: _f$column,
    #problem: _f$problem,
  };

  static UpdateProductInvalidValue _instantiate(DecodingData data) {
    return UpdateProductInvalidValue(data.dec(_f$column), data.dec(_f$problem));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductInvalidValueMappable {
  @override
  String toString() {
    return UpdateProductInvalidValueMapper.ensureInitialized().stringifyValue(
      this as UpdateProductInvalidValue,
    );
  }
}

class UpdateProductNotFoundMapper
    extends ClassMapperBase<UpdateProductNotFound> {
  UpdateProductNotFoundMapper._();

  static UpdateProductNotFoundMapper? _instance;
  static UpdateProductNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductNotFoundMapper._());
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductNotFound';

  @override
  final MappableFields<UpdateProductNotFound> fields = const {};

  static UpdateProductNotFound _instantiate(DecodingData data) {
    return UpdateProductNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductNotFoundMappable {
  @override
  String toString() {
    return UpdateProductNotFoundMapper.ensureInitialized().stringifyValue(
      this as UpdateProductNotFound,
    );
  }
}

class UpdateProductUniqueViolationMapper
    extends ClassMapperBase<UpdateProductUniqueViolation> {
  UpdateProductUniqueViolationMapper._();

  static UpdateProductUniqueViolationMapper? _instance;
  static UpdateProductUniqueViolationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductUniqueViolationMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductUniqueViolation';

  @override
  final MappableFields<UpdateProductUniqueViolation> fields = const {};

  static UpdateProductUniqueViolation _instantiate(DecodingData data) {
    return UpdateProductUniqueViolation();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductUniqueViolationMappable {
  @override
  String toString() {
    return UpdateProductUniqueViolationMapper.ensureInitialized()
        .stringifyValue(this as UpdateProductUniqueViolation);
  }
}

class UpdateProductConflictMapper
    extends ClassMapperBase<UpdateProductConflict> {
  UpdateProductConflictMapper._();

  static UpdateProductConflictMapper? _instance;
  static UpdateProductConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductConflictMapper._());
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductConflict';

  @override
  final MappableFields<UpdateProductConflict> fields = const {};

  static UpdateProductConflict _instantiate(DecodingData data) {
    return UpdateProductConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductConflictMappable {
  @override
  String toString() {
    return UpdateProductConflictMapper.ensureInitialized().stringifyValue(
      this as UpdateProductConflict,
    );
  }
}

class UpdateProductForbiddenMapper
    extends ClassMapperBase<UpdateProductForbidden> {
  UpdateProductForbiddenMapper._();

  static UpdateProductForbiddenMapper? _instance;
  static UpdateProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductForbiddenMapper._());
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductForbidden';

  @override
  final MappableFields<UpdateProductForbidden> fields = const {};

  static UpdateProductForbidden _instantiate(DecodingData data) {
    return UpdateProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductForbiddenMappable {
  @override
  String toString() {
    return UpdateProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as UpdateProductForbidden,
    );
  }
}

class UpdateProductRejectedMapper
    extends ClassMapperBase<UpdateProductRejected> {
  UpdateProductRejectedMapper._();

  static UpdateProductRejectedMapper? _instance;
  static UpdateProductRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UpdateProductRejectedMapper._());
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductRejected';

  static Option<String> _$message(UpdateProductRejected v) => v.message;
  static const Field<UpdateProductRejected, Option<String>> _f$message = Field(
    'message',
    _$message,
  );

  @override
  final MappableFields<UpdateProductRejected> fields = const {
    #message: _f$message,
  };

  static UpdateProductRejected _instantiate(DecodingData data) {
    return UpdateProductRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductRejectedMappable {
  @override
  String toString() {
    return UpdateProductRejectedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductRejected,
    );
  }
}

class UpdateProductMalformedRowMapper
    extends ClassMapperBase<UpdateProductMalformedRow> {
  UpdateProductMalformedRowMapper._();

  static UpdateProductMalformedRowMapper? _instance;
  static UpdateProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductMalformedRowMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductMalformedRow';

  static MappingFailure _$failure(UpdateProductMalformedRow v) => v.failure;
  static const Field<UpdateProductMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<UpdateProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static UpdateProductMalformedRow _instantiate(DecodingData data) {
    return UpdateProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductMalformedRowMappable {
  @override
  String toString() {
    return UpdateProductMalformedRowMapper.ensureInitialized().stringifyValue(
      this as UpdateProductMalformedRow,
    );
  }
}

class UpdateProductRateLimitedMapper
    extends ClassMapperBase<UpdateProductRateLimited> {
  UpdateProductRateLimitedMapper._();

  static UpdateProductRateLimitedMapper? _instance;
  static UpdateProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductRateLimitedMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductRateLimited';

  @override
  final MappableFields<UpdateProductRateLimited> fields = const {};

  static UpdateProductRateLimited _instantiate(DecodingData data) {
    return UpdateProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductRateLimitedMappable {
  @override
  String toString() {
    return UpdateProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductRateLimited,
    );
  }
}

class UpdateProductServerErrorMapper
    extends ClassMapperBase<UpdateProductServerError> {
  UpdateProductServerErrorMapper._();

  static UpdateProductServerErrorMapper? _instance;
  static UpdateProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductServerErrorMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductServerError';

  static int _$statusCode(UpdateProductServerError v) => v.statusCode;
  static const Field<UpdateProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<UpdateProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static UpdateProductServerError _instantiate(DecodingData data) {
    return UpdateProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductServerErrorMappable {
  @override
  String toString() {
    return UpdateProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as UpdateProductServerError,
    );
  }
}

class UpdateProductUnexpectedMapper
    extends ClassMapperBase<UpdateProductUnexpected> {
  UpdateProductUnexpectedMapper._();

  static UpdateProductUnexpectedMapper? _instance;
  static UpdateProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = UpdateProductUnexpectedMapper._(),
      );
      UpdateProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'UpdateProductUnexpected';

  static Object _$error(UpdateProductUnexpected v) => v.error;
  static const Field<UpdateProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(UpdateProductUnexpected v) => v.stackTrace;
  static const Field<UpdateProductUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<UpdateProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static UpdateProductUnexpected _instantiate(DecodingData data) {
    return UpdateProductUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UpdateProductUnexpectedMappable {
  @override
  String toString() {
    return UpdateProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as UpdateProductUnexpected,
    );
  }
}

