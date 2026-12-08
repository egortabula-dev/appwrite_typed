// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'aggregate_products_exception.dart';

class AggregateProductsExceptionMapper
    extends ClassMapperBase<AggregateProductsException> {
  AggregateProductsExceptionMapper._();

  static AggregateProductsExceptionMapper? _instance;
  static AggregateProductsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsExceptionMapper._(),
      );
      AggregateProductsNoConnectionMapper.ensureInitialized();
      AggregateProductsTimedOutMapper.ensureInitialized();
      AggregateProductsForbiddenMapper.ensureInitialized();
      AggregateProductsRejectedMapper.ensureInitialized();
      AggregateProductsMalformedRowMapper.ensureInitialized();
      AggregateProductsRateLimitedMapper.ensureInitialized();
      AggregateProductsServerErrorMapper.ensureInitialized();
      AggregateProductsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsException';

  @override
  final MappableFields<AggregateProductsException> fields = const {};

  static AggregateProductsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('AggregateProductsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsExceptionMappable {}

class AggregateProductsNoConnectionMapper
    extends ClassMapperBase<AggregateProductsNoConnection> {
  AggregateProductsNoConnectionMapper._();

  static AggregateProductsNoConnectionMapper? _instance;
  static AggregateProductsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsNoConnectionMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsNoConnection';

  @override
  final MappableFields<AggregateProductsNoConnection> fields = const {};

  static AggregateProductsNoConnection _instantiate(DecodingData data) {
    return AggregateProductsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsNoConnectionMappable {
  @override
  String toString() {
    return AggregateProductsNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as AggregateProductsNoConnection);
  }
}

class AggregateProductsTimedOutMapper
    extends ClassMapperBase<AggregateProductsTimedOut> {
  AggregateProductsTimedOutMapper._();

  static AggregateProductsTimedOutMapper? _instance;
  static AggregateProductsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsTimedOutMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsTimedOut';

  @override
  final MappableFields<AggregateProductsTimedOut> fields = const {};

  static AggregateProductsTimedOut _instantiate(DecodingData data) {
    return AggregateProductsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsTimedOutMappable {
  @override
  String toString() {
    return AggregateProductsTimedOutMapper.ensureInitialized().stringifyValue(
      this as AggregateProductsTimedOut,
    );
  }
}

class AggregateProductsForbiddenMapper
    extends ClassMapperBase<AggregateProductsForbidden> {
  AggregateProductsForbiddenMapper._();

  static AggregateProductsForbiddenMapper? _instance;
  static AggregateProductsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsForbiddenMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsForbidden';

  @override
  final MappableFields<AggregateProductsForbidden> fields = const {};

  static AggregateProductsForbidden _instantiate(DecodingData data) {
    return AggregateProductsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsForbiddenMappable {
  @override
  String toString() {
    return AggregateProductsForbiddenMapper.ensureInitialized().stringifyValue(
      this as AggregateProductsForbidden,
    );
  }
}

class AggregateProductsRejectedMapper
    extends ClassMapperBase<AggregateProductsRejected> {
  AggregateProductsRejectedMapper._();

  static AggregateProductsRejectedMapper? _instance;
  static AggregateProductsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsRejectedMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsRejected';

  static Option<String> _$message(AggregateProductsRejected v) => v.message;
  static const Field<AggregateProductsRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<AggregateProductsRejected> fields = const {
    #message: _f$message,
  };

  static AggregateProductsRejected _instantiate(DecodingData data) {
    return AggregateProductsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsRejectedMappable {
  @override
  String toString() {
    return AggregateProductsRejectedMapper.ensureInitialized().stringifyValue(
      this as AggregateProductsRejected,
    );
  }
}

class AggregateProductsMalformedRowMapper
    extends ClassMapperBase<AggregateProductsMalformedRow> {
  AggregateProductsMalformedRowMapper._();

  static AggregateProductsMalformedRowMapper? _instance;
  static AggregateProductsMalformedRowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsMalformedRowMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsMalformedRow';

  static MappingFailure _$failure(AggregateProductsMalformedRow v) => v.failure;
  static const Field<AggregateProductsMalformedRow, MappingFailure> _f$failure =
      Field('failure', _$failure);

  @override
  final MappableFields<AggregateProductsMalformedRow> fields = const {
    #failure: _f$failure,
  };

  static AggregateProductsMalformedRow _instantiate(DecodingData data) {
    return AggregateProductsMalformedRow(data.dec(_f$failure));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsMalformedRowMappable {
  @override
  String toString() {
    return AggregateProductsMalformedRowMapper.ensureInitialized()
        .stringifyValue(this as AggregateProductsMalformedRow);
  }
}

class AggregateProductsRateLimitedMapper
    extends ClassMapperBase<AggregateProductsRateLimited> {
  AggregateProductsRateLimitedMapper._();

  static AggregateProductsRateLimitedMapper? _instance;
  static AggregateProductsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsRateLimitedMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsRateLimited';

  @override
  final MappableFields<AggregateProductsRateLimited> fields = const {};

  static AggregateProductsRateLimited _instantiate(DecodingData data) {
    return AggregateProductsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsRateLimitedMappable {
  @override
  String toString() {
    return AggregateProductsRateLimitedMapper.ensureInitialized()
        .stringifyValue(this as AggregateProductsRateLimited);
  }
}

class AggregateProductsServerErrorMapper
    extends ClassMapperBase<AggregateProductsServerError> {
  AggregateProductsServerErrorMapper._();

  static AggregateProductsServerErrorMapper? _instance;
  static AggregateProductsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsServerErrorMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsServerError';

  static int _$statusCode(AggregateProductsServerError v) => v.statusCode;
  static const Field<AggregateProductsServerError, int> _f$statusCode = Field(
    'statusCode',
    _$statusCode,
  );

  @override
  final MappableFields<AggregateProductsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static AggregateProductsServerError _instantiate(DecodingData data) {
    return AggregateProductsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsServerErrorMappable {
  @override
  String toString() {
    return AggregateProductsServerErrorMapper.ensureInitialized()
        .stringifyValue(this as AggregateProductsServerError);
  }
}

class AggregateProductsUnexpectedMapper
    extends ClassMapperBase<AggregateProductsUnexpected> {
  AggregateProductsUnexpectedMapper._();

  static AggregateProductsUnexpectedMapper? _instance;
  static AggregateProductsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = AggregateProductsUnexpectedMapper._(),
      );
      AggregateProductsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'AggregateProductsUnexpected';

  static Object _$error(AggregateProductsUnexpected v) => v.error;
  static const Field<AggregateProductsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(AggregateProductsUnexpected v) => v.stackTrace;
  static const Field<AggregateProductsUnexpected, StackTrace> _f$stackTrace =
      Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<AggregateProductsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static AggregateProductsUnexpected _instantiate(DecodingData data) {
    return AggregateProductsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin AggregateProductsUnexpectedMappable {
  @override
  String toString() {
    return AggregateProductsUnexpectedMapper.ensureInitialized().stringifyValue(
      this as AggregateProductsUnexpected,
    );
  }
}

