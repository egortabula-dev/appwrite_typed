// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'get_product_permissions_exception.dart';

class GetProductPermissionsExceptionMapper
    extends ClassMapperBase<GetProductPermissionsException> {
  GetProductPermissionsExceptionMapper._();

  static GetProductPermissionsExceptionMapper? _instance;
  static GetProductPermissionsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsExceptionMapper._(),
      );
      GetProductPermissionsNoConnectionMapper.ensureInitialized();
      GetProductPermissionsTimedOutMapper.ensureInitialized();
      GetProductPermissionsNotFoundMapper.ensureInitialized();
      GetProductPermissionsForbiddenMapper.ensureInitialized();
      GetProductPermissionsRateLimitedMapper.ensureInitialized();
      GetProductPermissionsServerErrorMapper.ensureInitialized();
      GetProductPermissionsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsException';

  @override
  final MappableFields<GetProductPermissionsException> fields = const {};

  static GetProductPermissionsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('GetProductPermissionsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsExceptionMappable {}

class GetProductPermissionsNoConnectionMapper
    extends ClassMapperBase<GetProductPermissionsNoConnection> {
  GetProductPermissionsNoConnectionMapper._();

  static GetProductPermissionsNoConnectionMapper? _instance;
  static GetProductPermissionsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsNoConnectionMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsNoConnection';

  @override
  final MappableFields<GetProductPermissionsNoConnection> fields = const {};

  static GetProductPermissionsNoConnection _instantiate(DecodingData data) {
    return GetProductPermissionsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsNoConnectionMappable {
  @override
  String toString() {
    return GetProductPermissionsNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsNoConnection);
  }
}

class GetProductPermissionsTimedOutMapper
    extends ClassMapperBase<GetProductPermissionsTimedOut> {
  GetProductPermissionsTimedOutMapper._();

  static GetProductPermissionsTimedOutMapper? _instance;
  static GetProductPermissionsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsTimedOutMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsTimedOut';

  @override
  final MappableFields<GetProductPermissionsTimedOut> fields = const {};

  static GetProductPermissionsTimedOut _instantiate(DecodingData data) {
    return GetProductPermissionsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsTimedOutMappable {
  @override
  String toString() {
    return GetProductPermissionsTimedOutMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsTimedOut);
  }
}

class GetProductPermissionsNotFoundMapper
    extends ClassMapperBase<GetProductPermissionsNotFound> {
  GetProductPermissionsNotFoundMapper._();

  static GetProductPermissionsNotFoundMapper? _instance;
  static GetProductPermissionsNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsNotFoundMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsNotFound';

  @override
  final MappableFields<GetProductPermissionsNotFound> fields = const {};

  static GetProductPermissionsNotFound _instantiate(DecodingData data) {
    return GetProductPermissionsNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsNotFoundMappable {
  @override
  String toString() {
    return GetProductPermissionsNotFoundMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsNotFound);
  }
}

class GetProductPermissionsForbiddenMapper
    extends ClassMapperBase<GetProductPermissionsForbidden> {
  GetProductPermissionsForbiddenMapper._();

  static GetProductPermissionsForbiddenMapper? _instance;
  static GetProductPermissionsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsForbiddenMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsForbidden';

  @override
  final MappableFields<GetProductPermissionsForbidden> fields = const {};

  static GetProductPermissionsForbidden _instantiate(DecodingData data) {
    return GetProductPermissionsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsForbiddenMappable {
  @override
  String toString() {
    return GetProductPermissionsForbiddenMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsForbidden);
  }
}

class GetProductPermissionsRateLimitedMapper
    extends ClassMapperBase<GetProductPermissionsRateLimited> {
  GetProductPermissionsRateLimitedMapper._();

  static GetProductPermissionsRateLimitedMapper? _instance;
  static GetProductPermissionsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsRateLimitedMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsRateLimited';

  @override
  final MappableFields<GetProductPermissionsRateLimited> fields = const {};

  static GetProductPermissionsRateLimited _instantiate(DecodingData data) {
    return GetProductPermissionsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsRateLimitedMappable {
  @override
  String toString() {
    return GetProductPermissionsRateLimitedMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsRateLimited);
  }
}

class GetProductPermissionsServerErrorMapper
    extends ClassMapperBase<GetProductPermissionsServerError> {
  GetProductPermissionsServerErrorMapper._();

  static GetProductPermissionsServerErrorMapper? _instance;
  static GetProductPermissionsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsServerErrorMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsServerError';

  static int _$statusCode(GetProductPermissionsServerError v) => v.statusCode;
  static const Field<GetProductPermissionsServerError, int> _f$statusCode =
      Field('statusCode', _$statusCode);

  @override
  final MappableFields<GetProductPermissionsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static GetProductPermissionsServerError _instantiate(DecodingData data) {
    return GetProductPermissionsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsServerErrorMappable {
  @override
  String toString() {
    return GetProductPermissionsServerErrorMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsServerError);
  }
}

class GetProductPermissionsUnexpectedMapper
    extends ClassMapperBase<GetProductPermissionsUnexpected> {
  GetProductPermissionsUnexpectedMapper._();

  static GetProductPermissionsUnexpectedMapper? _instance;
  static GetProductPermissionsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = GetProductPermissionsUnexpectedMapper._(),
      );
      GetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'GetProductPermissionsUnexpected';

  static Object _$error(GetProductPermissionsUnexpected v) => v.error;
  static const Field<GetProductPermissionsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(GetProductPermissionsUnexpected v) =>
      v.stackTrace;
  static const Field<GetProductPermissionsUnexpected, StackTrace>
  _f$stackTrace = Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<GetProductPermissionsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static GetProductPermissionsUnexpected _instantiate(DecodingData data) {
    return GetProductPermissionsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin GetProductPermissionsUnexpectedMappable {
  @override
  String toString() {
    return GetProductPermissionsUnexpectedMapper.ensureInitialized()
        .stringifyValue(this as GetProductPermissionsUnexpected);
  }
}

