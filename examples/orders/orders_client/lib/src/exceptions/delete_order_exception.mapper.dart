// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_order_exception.dart';

class DeleteOrderExceptionMapper extends ClassMapperBase<DeleteOrderException> {
  DeleteOrderExceptionMapper._();

  static DeleteOrderExceptionMapper? _instance;
  static DeleteOrderExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderExceptionMapper._());
      DeleteOrderNoConnectionMapper.ensureInitialized();
      DeleteOrderTimedOutMapper.ensureInitialized();
      DeleteOrderNotFoundMapper.ensureInitialized();
      DeleteOrderRestrictedMapper.ensureInitialized();
      DeleteOrderForbiddenMapper.ensureInitialized();
      DeleteOrderRateLimitedMapper.ensureInitialized();
      DeleteOrderServerErrorMapper.ensureInitialized();
      DeleteOrderUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderException';

  @override
  final MappableFields<DeleteOrderException> fields = const {};

  static DeleteOrderException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteOrderException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderExceptionMappable {}

class DeleteOrderNoConnectionMapper
    extends ClassMapperBase<DeleteOrderNoConnection> {
  DeleteOrderNoConnectionMapper._();

  static DeleteOrderNoConnectionMapper? _instance;
  static DeleteOrderNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteOrderNoConnectionMapper._(),
      );
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderNoConnection';

  @override
  final MappableFields<DeleteOrderNoConnection> fields = const {};

  static DeleteOrderNoConnection _instantiate(DecodingData data) {
    return DeleteOrderNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderNoConnectionMappable {
  @override
  String toString() {
    return DeleteOrderNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderNoConnection,
    );
  }
}

class DeleteOrderTimedOutMapper extends ClassMapperBase<DeleteOrderTimedOut> {
  DeleteOrderTimedOutMapper._();

  static DeleteOrderTimedOutMapper? _instance;
  static DeleteOrderTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderTimedOutMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderTimedOut';

  @override
  final MappableFields<DeleteOrderTimedOut> fields = const {};

  static DeleteOrderTimedOut _instantiate(DecodingData data) {
    return DeleteOrderTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderTimedOutMappable {
  @override
  String toString() {
    return DeleteOrderTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderTimedOut,
    );
  }
}

class DeleteOrderNotFoundMapper extends ClassMapperBase<DeleteOrderNotFound> {
  DeleteOrderNotFoundMapper._();

  static DeleteOrderNotFoundMapper? _instance;
  static DeleteOrderNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderNotFoundMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderNotFound';

  @override
  final MappableFields<DeleteOrderNotFound> fields = const {};

  static DeleteOrderNotFound _instantiate(DecodingData data) {
    return DeleteOrderNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderNotFoundMappable {
  @override
  String toString() {
    return DeleteOrderNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderNotFound,
    );
  }
}

class DeleteOrderRestrictedMapper
    extends ClassMapperBase<DeleteOrderRestricted> {
  DeleteOrderRestrictedMapper._();

  static DeleteOrderRestrictedMapper? _instance;
  static DeleteOrderRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderRestrictedMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderRestricted';

  @override
  final MappableFields<DeleteOrderRestricted> fields = const {};

  static DeleteOrderRestricted _instantiate(DecodingData data) {
    return DeleteOrderRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderRestrictedMappable {
  @override
  String toString() {
    return DeleteOrderRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderRestricted,
    );
  }
}

class DeleteOrderForbiddenMapper extends ClassMapperBase<DeleteOrderForbidden> {
  DeleteOrderForbiddenMapper._();

  static DeleteOrderForbiddenMapper? _instance;
  static DeleteOrderForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderForbiddenMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderForbidden';

  @override
  final MappableFields<DeleteOrderForbidden> fields = const {};

  static DeleteOrderForbidden _instantiate(DecodingData data) {
    return DeleteOrderForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderForbiddenMappable {
  @override
  String toString() {
    return DeleteOrderForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderForbidden,
    );
  }
}

class DeleteOrderRateLimitedMapper
    extends ClassMapperBase<DeleteOrderRateLimited> {
  DeleteOrderRateLimitedMapper._();

  static DeleteOrderRateLimitedMapper? _instance;
  static DeleteOrderRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderRateLimitedMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderRateLimited';

  @override
  final MappableFields<DeleteOrderRateLimited> fields = const {};

  static DeleteOrderRateLimited _instantiate(DecodingData data) {
    return DeleteOrderRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderRateLimitedMappable {
  @override
  String toString() {
    return DeleteOrderRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderRateLimited,
    );
  }
}

class DeleteOrderServerErrorMapper
    extends ClassMapperBase<DeleteOrderServerError> {
  DeleteOrderServerErrorMapper._();

  static DeleteOrderServerErrorMapper? _instance;
  static DeleteOrderServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderServerErrorMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderServerError';

  static int _$statusCode(DeleteOrderServerError v) => v.statusCode;
  static const Field<DeleteOrderServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteOrderServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteOrderServerError _instantiate(DecodingData data) {
    return DeleteOrderServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderServerErrorMappable {
  @override
  String toString() {
    return DeleteOrderServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderServerError,
    );
  }
}

class DeleteOrderUnexpectedMapper
    extends ClassMapperBase<DeleteOrderUnexpected> {
  DeleteOrderUnexpectedMapper._();

  static DeleteOrderUnexpectedMapper? _instance;
  static DeleteOrderUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteOrderUnexpectedMapper._());
      DeleteOrderExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteOrderUnexpected';

  static Object _$error(DeleteOrderUnexpected v) => v.error;
  static const Field<DeleteOrderUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteOrderUnexpected v) => v.stackTrace;
  static const Field<DeleteOrderUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteOrderUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteOrderUnexpected _instantiate(DecodingData data) {
    return DeleteOrderUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteOrderUnexpectedMappable {
  @override
  String toString() {
    return DeleteOrderUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteOrderUnexpected,
    );
  }
}

