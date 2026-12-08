// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'increment_product_exception.dart';

class IncrementProductExceptionMapper
    extends ClassMapperBase<IncrementProductException> {
  IncrementProductExceptionMapper._();

  static IncrementProductExceptionMapper? _instance;
  static IncrementProductExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductExceptionMapper._(),
      );
      IncrementProductNoConnectionMapper.ensureInitialized();
      IncrementProductTimedOutMapper.ensureInitialized();
      IncrementProductNotFoundMapper.ensureInitialized();
      IncrementProductLimitReachedMapper.ensureInitialized();
      IncrementProductForbiddenMapper.ensureInitialized();
      IncrementProductRejectedMapper.ensureInitialized();
      IncrementProductMalformedRowMapper.ensureInitialized();
      IncrementProductRateLimitedMapper.ensureInitialized();
      IncrementProductServerErrorMapper.ensureInitialized();
      IncrementProductUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductException';

  @override
  final MappableFields<IncrementProductException> fields = const {};

  static IncrementProductException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('IncrementProductException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductExceptionMappable {}

class IncrementProductNoConnectionMapper
    extends ClassMapperBase<IncrementProductNoConnection> {
  IncrementProductNoConnectionMapper._();

  static IncrementProductNoConnectionMapper? _instance;
  static IncrementProductNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductNoConnectionMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductNoConnection';

  @override
  final MappableFields<IncrementProductNoConnection> fields = const {};

  static IncrementProductNoConnection _instantiate(DecodingData data) {
    return IncrementProductNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductNoConnectionMappable {
  @override
  String toString() {
    return IncrementProductNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as IncrementProductNoConnection);
  }
}

class IncrementProductTimedOutMapper
    extends ClassMapperBase<IncrementProductTimedOut> {
  IncrementProductTimedOutMapper._();

  static IncrementProductTimedOutMapper? _instance;
  static IncrementProductTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductTimedOutMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductTimedOut';

  @override
  final MappableFields<IncrementProductTimedOut> fields = const {};

  static IncrementProductTimedOut _instantiate(DecodingData data) {
    return IncrementProductTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductTimedOutMappable {
  @override
  String toString() {
    return IncrementProductTimedOutMapper.ensureInitialized().stringifyValue(
      this as IncrementProductTimedOut,
    );
  }
}

class IncrementProductNotFoundMapper
    extends ClassMapperBase<IncrementProductNotFound> {
  IncrementProductNotFoundMapper._();

  static IncrementProductNotFoundMapper? _instance;
  static IncrementProductNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductNotFoundMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductNotFound';

  @override
  final MappableFields<IncrementProductNotFound> fields = const {};

  static IncrementProductNotFound _instantiate(DecodingData data) {
    return IncrementProductNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductNotFoundMappable {
  @override
  String toString() {
    return IncrementProductNotFoundMapper.ensureInitialized().stringifyValue(
      this as IncrementProductNotFound,
    );
  }
}

class IncrementProductLimitReachedMapper
    extends ClassMapperBase<IncrementProductLimitReached> {
  IncrementProductLimitReachedMapper._();

  static IncrementProductLimitReachedMapper? _instance;
  static IncrementProductLimitReachedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductLimitReachedMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductLimitReached';

  @override
  final MappableFields<IncrementProductLimitReached> fields = const {};

  static IncrementProductLimitReached _instantiate(DecodingData data) {
    return IncrementProductLimitReached();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductLimitReachedMappable {
  @override
  String toString() {
    return IncrementProductLimitReachedMapper.ensureInitialized()
        .stringifyValue(this as IncrementProductLimitReached);
  }
}

class IncrementProductForbiddenMapper
    extends ClassMapperBase<IncrementProductForbidden> {
  IncrementProductForbiddenMapper._();

  static IncrementProductForbiddenMapper? _instance;
  static IncrementProductForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductForbiddenMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductForbidden';

  @override
  final MappableFields<IncrementProductForbidden> fields = const {};

  static IncrementProductForbidden _instantiate(DecodingData data) {
    return IncrementProductForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductForbiddenMappable {
  @override
  String toString() {
    return IncrementProductForbiddenMapper.ensureInitialized().stringifyValue(
      this as IncrementProductForbidden,
    );
  }
}

class IncrementProductRejectedMapper
    extends ClassMapperBase<IncrementProductRejected> {
  IncrementProductRejectedMapper._();

  static IncrementProductRejectedMapper? _instance;
  static IncrementProductRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductRejectedMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductRejected';

  static Option<String> _$message(IncrementProductRejected v) => v.message;
  static const Field<IncrementProductRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<IncrementProductRejected> fields = const {
    #message: _f$message,
  };

  static IncrementProductRejected _instantiate(DecodingData data) {
    return IncrementProductRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductRejectedMappable {
  @override
  String toString() {
    return IncrementProductRejectedMapper.ensureInitialized().stringifyValue(
      this as IncrementProductRejected,
    );
  }
}

class IncrementProductMalformedRowMapper
    extends ClassMapperBase<IncrementProductMalformedRow> {
  IncrementProductMalformedRowMapper._();

  static IncrementProductMalformedRowMapper? _instance;
  static IncrementProductMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductMalformedRowMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductMalformedRow';

  static MappingFailure _$failure(IncrementProductMalformedRow v) => v.failure;
  static const Field<IncrementProductMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<IncrementProductMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static IncrementProductMalformedRow _instantiate(DecodingData data) {
    return IncrementProductMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductMalformedRowMappable {
  @override
  String toString() {
    return IncrementProductMalformedRowMapper.ensureInitialized()
        .stringifyValue(this as IncrementProductMalformedRow);
  }
}

class IncrementProductRateLimitedMapper
    extends ClassMapperBase<IncrementProductRateLimited> {
  IncrementProductRateLimitedMapper._();

  static IncrementProductRateLimitedMapper? _instance;
  static IncrementProductRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductRateLimitedMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductRateLimited';

  @override
  final MappableFields<IncrementProductRateLimited> fields = const {};

  static IncrementProductRateLimited _instantiate(DecodingData data) {
    return IncrementProductRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductRateLimitedMappable {
  @override
  String toString() {
    return IncrementProductRateLimitedMapper.ensureInitialized().stringifyValue(
      this as IncrementProductRateLimited,
    );
  }
}

class IncrementProductServerErrorMapper
    extends ClassMapperBase<IncrementProductServerError> {
  IncrementProductServerErrorMapper._();

  static IncrementProductServerErrorMapper? _instance;
  static IncrementProductServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductServerErrorMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductServerError';

  static int _$statusCode(IncrementProductServerError v) => v.statusCode;
  static const Field<IncrementProductServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<IncrementProductServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static IncrementProductServerError _instantiate(DecodingData data) {
    return IncrementProductServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductServerErrorMappable {
  @override
  String toString() {
    return IncrementProductServerErrorMapper.ensureInitialized().stringifyValue(
      this as IncrementProductServerError,
    );
  }
}

class IncrementProductUnexpectedMapper
    extends ClassMapperBase<IncrementProductUnexpected> {
  IncrementProductUnexpectedMapper._();

  static IncrementProductUnexpectedMapper? _instance;
  static IncrementProductUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = IncrementProductUnexpectedMapper._(),
      );
      IncrementProductExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'IncrementProductUnexpected';

  static Object _$error(IncrementProductUnexpected v) => v.error;
  static const Field<IncrementProductUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(IncrementProductUnexpected v) => v.stackTrace;
  static const Field<IncrementProductUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<IncrementProductUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static IncrementProductUnexpected _instantiate(DecodingData data) {
    return IncrementProductUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin IncrementProductUnexpectedMappable {
  @override
  String toString() {
    return IncrementProductUnexpectedMapper.ensureInitialized().stringifyValue(
      this as IncrementProductUnexpected,
    );
  }
}

