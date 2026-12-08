// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'set_product_permissions_exception.dart';

class SetProductPermissionsExceptionMapper
    extends ClassMapperBase<SetProductPermissionsException> {
  SetProductPermissionsExceptionMapper._();

  static SetProductPermissionsExceptionMapper? _instance;
  static SetProductPermissionsExceptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsExceptionMapper._(),
      );
      SetProductPermissionsNoConnectionMapper.ensureInitialized();
      SetProductPermissionsTimedOutMapper.ensureInitialized();
      SetProductPermissionsNotFoundMapper.ensureInitialized();
      SetProductPermissionsForbiddenMapper.ensureInitialized();
      SetProductPermissionsRejectedMapper.ensureInitialized();
      SetProductPermissionsConflictMapper.ensureInitialized();
      SetProductPermissionsRateLimitedMapper.ensureInitialized();
      SetProductPermissionsServerErrorMapper.ensureInitialized();
      SetProductPermissionsUnexpectedMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsException';

  @override
  final MappableFields<SetProductPermissionsException> fields = const {};

  static SetProductPermissionsException _instantiate(DecodingData data) {
    throw MapperException.missingConstructor('SetProductPermissionsException');
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsExceptionMappable {}

class SetProductPermissionsNoConnectionMapper
    extends ClassMapperBase<SetProductPermissionsNoConnection> {
  SetProductPermissionsNoConnectionMapper._();

  static SetProductPermissionsNoConnectionMapper? _instance;
  static SetProductPermissionsNoConnectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsNoConnectionMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsNoConnection';

  @override
  final MappableFields<SetProductPermissionsNoConnection> fields = const {};

  static SetProductPermissionsNoConnection _instantiate(DecodingData data) {
    return SetProductPermissionsNoConnection();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsNoConnectionMappable {
  @override
  String toString() {
    return SetProductPermissionsNoConnectionMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsNoConnection);
  }
}

class SetProductPermissionsTimedOutMapper
    extends ClassMapperBase<SetProductPermissionsTimedOut> {
  SetProductPermissionsTimedOutMapper._();

  static SetProductPermissionsTimedOutMapper? _instance;
  static SetProductPermissionsTimedOutMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsTimedOutMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsTimedOut';

  @override
  final MappableFields<SetProductPermissionsTimedOut> fields = const {};

  static SetProductPermissionsTimedOut _instantiate(DecodingData data) {
    return SetProductPermissionsTimedOut();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsTimedOutMappable {
  @override
  String toString() {
    return SetProductPermissionsTimedOutMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsTimedOut);
  }
}

class SetProductPermissionsNotFoundMapper
    extends ClassMapperBase<SetProductPermissionsNotFound> {
  SetProductPermissionsNotFoundMapper._();

  static SetProductPermissionsNotFoundMapper? _instance;
  static SetProductPermissionsNotFoundMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsNotFoundMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsNotFound';

  @override
  final MappableFields<SetProductPermissionsNotFound> fields = const {};

  static SetProductPermissionsNotFound _instantiate(DecodingData data) {
    return SetProductPermissionsNotFound();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsNotFoundMappable {
  @override
  String toString() {
    return SetProductPermissionsNotFoundMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsNotFound);
  }
}

class SetProductPermissionsForbiddenMapper
    extends ClassMapperBase<SetProductPermissionsForbidden> {
  SetProductPermissionsForbiddenMapper._();

  static SetProductPermissionsForbiddenMapper? _instance;
  static SetProductPermissionsForbiddenMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsForbiddenMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsForbidden';

  @override
  final MappableFields<SetProductPermissionsForbidden> fields = const {};

  static SetProductPermissionsForbidden _instantiate(DecodingData data) {
    return SetProductPermissionsForbidden();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsForbiddenMappable {
  @override
  String toString() {
    return SetProductPermissionsForbiddenMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsForbidden);
  }
}

class SetProductPermissionsRejectedMapper
    extends ClassMapperBase<SetProductPermissionsRejected> {
  SetProductPermissionsRejectedMapper._();

  static SetProductPermissionsRejectedMapper? _instance;
  static SetProductPermissionsRejectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsRejectedMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsRejected';

  static Option<String> _$message(SetProductPermissionsRejected v) => v.message;
  static const Field<SetProductPermissionsRejected, Option<String>> _f$message =
      Field('message', _$message);

  @override
  final MappableFields<SetProductPermissionsRejected> fields = const {
    #message: _f$message,
  };

  static SetProductPermissionsRejected _instantiate(DecodingData data) {
    return SetProductPermissionsRejected(data.dec(_f$message));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsRejectedMappable {
  @override
  String toString() {
    return SetProductPermissionsRejectedMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsRejected);
  }
}

class SetProductPermissionsConflictMapper
    extends ClassMapperBase<SetProductPermissionsConflict> {
  SetProductPermissionsConflictMapper._();

  static SetProductPermissionsConflictMapper? _instance;
  static SetProductPermissionsConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsConflictMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsConflict';

  @override
  final MappableFields<SetProductPermissionsConflict> fields = const {};

  static SetProductPermissionsConflict _instantiate(DecodingData data) {
    return SetProductPermissionsConflict();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsConflictMappable {
  @override
  String toString() {
    return SetProductPermissionsConflictMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsConflict);
  }
}

class SetProductPermissionsRateLimitedMapper
    extends ClassMapperBase<SetProductPermissionsRateLimited> {
  SetProductPermissionsRateLimitedMapper._();

  static SetProductPermissionsRateLimitedMapper? _instance;
  static SetProductPermissionsRateLimitedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsRateLimitedMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsRateLimited';

  @override
  final MappableFields<SetProductPermissionsRateLimited> fields = const {};

  static SetProductPermissionsRateLimited _instantiate(DecodingData data) {
    return SetProductPermissionsRateLimited();
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsRateLimitedMappable {
  @override
  String toString() {
    return SetProductPermissionsRateLimitedMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsRateLimited);
  }
}

class SetProductPermissionsServerErrorMapper
    extends ClassMapperBase<SetProductPermissionsServerError> {
  SetProductPermissionsServerErrorMapper._();

  static SetProductPermissionsServerErrorMapper? _instance;
  static SetProductPermissionsServerErrorMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsServerErrorMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsServerError';

  static int _$statusCode(SetProductPermissionsServerError v) => v.statusCode;
  static const Field<SetProductPermissionsServerError, int> _f$statusCode =
      Field('statusCode', _$statusCode);

  @override
  final MappableFields<SetProductPermissionsServerError> fields = const {
    #statusCode: _f$statusCode,
  };

  static SetProductPermissionsServerError _instantiate(DecodingData data) {
    return SetProductPermissionsServerError(data.dec(_f$statusCode));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsServerErrorMappable {
  @override
  String toString() {
    return SetProductPermissionsServerErrorMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsServerError);
  }
}

class SetProductPermissionsUnexpectedMapper
    extends ClassMapperBase<SetProductPermissionsUnexpected> {
  SetProductPermissionsUnexpectedMapper._();

  static SetProductPermissionsUnexpectedMapper? _instance;
  static SetProductPermissionsUnexpectedMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SetProductPermissionsUnexpectedMapper._(),
      );
      SetProductPermissionsExceptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SetProductPermissionsUnexpected';

  static Object _$error(SetProductPermissionsUnexpected v) => v.error;
  static const Field<SetProductPermissionsUnexpected, Object> _f$error = Field(
    'error',
    _$error,
  );
  static StackTrace _$stackTrace(SetProductPermissionsUnexpected v) =>
      v.stackTrace;
  static const Field<SetProductPermissionsUnexpected, StackTrace>
  _f$stackTrace = Field('stackTrace', _$stackTrace);

  @override
  final MappableFields<SetProductPermissionsUnexpected> fields = const {
    #error: _f$error,
    #stackTrace: _f$stackTrace,
  };

  static SetProductPermissionsUnexpected _instantiate(DecodingData data) {
    return SetProductPermissionsUnexpected(
      data.dec(_f$error),
      data.dec(_f$stackTrace),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin SetProductPermissionsUnexpectedMappable {
  @override
  String toString() {
    return SetProductPermissionsUnexpectedMapper.ensureInitialized()
        .stringifyValue(this as SetProductPermissionsUnexpected);
  }
}

