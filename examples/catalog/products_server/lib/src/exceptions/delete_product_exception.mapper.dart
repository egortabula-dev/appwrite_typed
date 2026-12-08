// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'delete_product_exception.dart';

class DeleteProductExceptionMapper
    extends ClassMapperBase<DeleteProductException> {
  DeleteProductExceptionMapper._();

  static DeleteProductExceptionMapper? _instance;
  static DeleteProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductExceptionMapper._());
      DeleteProductNoConnectionMapper.ensureInitialized();
      DeleteProductTimedOutMapper.ensureInitialized();
      DeleteProductNotFoundMapper.ensureInitialized();
      DeleteProductRestrictedMapper.ensureInitialized();
      DeleteProductForbiddenMapper.ensureInitialized();
      DeleteProductRateLimitedMapper.ensureInitialized();
      DeleteProductServerErrorMapper.ensureInitialized();
      DeleteProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductException';

  @override
  final MappableFields<DeleteProductException> fields = const {};

  static DeleteProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('DeleteProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductExceptionMappable {}

class DeleteProductNoConnectionMapper
    extends ClassMapperBase<DeleteProductNoConnection> {
  DeleteProductNoConnectionMapper._();

  static DeleteProductNoConnectionMapper? _instance;
  static DeleteProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductNoConnectionMapper._(),
      );
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductNoConnection';

  @override
  final MappableFields<DeleteProductNoConnection> fields = const {};

  static DeleteProductNoConnection _instantiate(DecodingData data) {
    return DeleteProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductNoConnectionMappable {
  @override
  String toString() {
    return DeleteProductNoConnectionMapper.ensureInitialized().stringifyValue(
      this as DeleteProductNoConnection,
    );
  }
}

class DeleteProductTimedOutMapper
    extends ClassMapperBase<DeleteProductTimedOut> {
  DeleteProductTimedOutMapper._();

  static DeleteProductTimedOutMapper? _instance;
  static DeleteProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductTimedOutMapper._());
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductTimedOut';

  @override
  final MappableFields<DeleteProductTimedOut> fields = const {};

  static DeleteProductTimedOut _instantiate(DecodingData data) {
    return DeleteProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductTimedOutMappable {
  @override
  String toString() {
    return DeleteProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as DeleteProductTimedOut,
    );
  }
}

class DeleteProductNotFoundMapper
    extends ClassMapperBase<DeleteProductNotFound> {
  DeleteProductNotFoundMapper._();

  static DeleteProductNotFoundMapper? _instance;
  static DeleteProductNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductNotFoundMapper._());
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductNotFound';

  @override
  final MappableFields<DeleteProductNotFound> fields = const {};

  static DeleteProductNotFound _instantiate(DecodingData data) {
    return DeleteProductNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductNotFoundMappable {
  @override
  String toString() {
    return DeleteProductNotFoundMapper.ensureInitialized().stringifyValue(
      this as DeleteProductNotFound,
    );
  }
}

class DeleteProductRestrictedMapper
    extends ClassMapperBase<DeleteProductRestricted> {
  DeleteProductRestrictedMapper._();

  static DeleteProductRestrictedMapper? _instance;
  static DeleteProductRestrictedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductRestrictedMapper._(),
      );
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductRestricted';

  @override
  final MappableFields<DeleteProductRestricted> fields = const {};

  static DeleteProductRestricted _instantiate(DecodingData data) {
    return DeleteProductRestricted();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductRestrictedMappable {
  @override
  String toString() {
    return DeleteProductRestrictedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductRestricted,
    );
  }
}

class DeleteProductForbiddenMapper
    extends ClassMapperBase<DeleteProductForbidden> {
  DeleteProductForbiddenMapper._();

  static DeleteProductForbiddenMapper? _instance;
  static DeleteProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DeleteProductForbiddenMapper._());
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductForbidden';

  @override
  final MappableFields<DeleteProductForbidden> fields = const {};

  static DeleteProductForbidden _instantiate(DecodingData data) {
    return DeleteProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductForbiddenMappable {
  @override
  String toString() {
    return DeleteProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as DeleteProductForbidden,
    );
  }
}

class DeleteProductRateLimitedMapper
    extends ClassMapperBase<DeleteProductRateLimited> {
  DeleteProductRateLimitedMapper._();

  static DeleteProductRateLimitedMapper? _instance;
  static DeleteProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductRateLimitedMapper._(),
      );
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductRateLimited';

  @override
  final MappableFields<DeleteProductRateLimited> fields = const {};

  static DeleteProductRateLimited _instantiate(DecodingData data) {
    return DeleteProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductRateLimitedMappable {
  @override
  String toString() {
    return DeleteProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductRateLimited,
    );
  }
}

class DeleteProductServerErrorMapper
    extends ClassMapperBase<DeleteProductServerError> {
  DeleteProductServerErrorMapper._();

  static DeleteProductServerErrorMapper? _instance;
  static DeleteProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductServerErrorMapper._(),
      );
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductServerError';

  static int _$statusCode(DeleteProductServerError v) => v.statusCode;
  static const Field<DeleteProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<DeleteProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static DeleteProductServerError _instantiate(DecodingData data) {
    return DeleteProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductServerErrorMappable {
  @override
  String toString() {
    return DeleteProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as DeleteProductServerError,
    );
  }
}

class DeleteProductUnexpectedMapper
    extends ClassMapperBase<DeleteProductUnexpected> {
  DeleteProductUnexpectedMapper._();

  static DeleteProductUnexpectedMapper? _instance;
  static DeleteProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DeleteProductUnexpectedMapper._(),
      );
      DeleteProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DeleteProductUnexpected';

  static Object _$error(DeleteProductUnexpected v) => v.error;
  static const Field<DeleteProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(DeleteProductUnexpected v) => v.stackTrace;
  static const Field<DeleteProductUnexpected, StackTrace> _f$stackTrace = Field(
    'stackTrace',
    _$stackTrace,
  );

  @override
  final MappableFields<DeleteProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static DeleteProductUnexpected _instantiate(DecodingData data) {
    return DeleteProductUnexpected(data.dec(_f$error), data.dec(_f$stackTrace));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin DeleteProductUnexpectedMappable {
  @override
  String toString() {
    return DeleteProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as DeleteProductUnexpected,
    );
  }
}

