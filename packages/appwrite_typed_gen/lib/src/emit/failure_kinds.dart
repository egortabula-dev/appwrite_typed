/// The `FailureKind` of the core for what a generated family is made of.
library;

/// The kind of every variant a generated family has by itself, by the name
/// of the variant.
const kindOfVariant = {
  'NoConnection': 'noConnection',
  'TimedOut': 'timedOut',
  'RateLimited': 'rateLimited',
  'ServerError': 'serverError',
  'DidNotFinish': 'serverError',
  'Unavailable': 'unavailable',
  'Forbidden': 'forbidden',
  'NotFound': 'notFound',
  'CursorNotFound': 'notFound',
  'AlreadyExists': 'alreadyExists',
  'UniqueViolation': 'alreadyExists',
  'Conflict': 'conflict',
  'LimitReached': 'conflict',
  'Restricted': 'conflict',
  'Rejected': 'rejected',
  'NothingToUpdate': 'rejected',
  'InvalidOperator': 'rejected',
  'InvalidValue': 'rejected',
  'TooManyRows': 'rejected',
  'Malformed': 'malformed',
  'MalformedRow': 'malformed',
  'UnknownStatus': 'malformed',
  'Unexpected': 'unexpected',
};

/// The kind of a refusal of a function, by the [status] the spec gives it.
String kindOfStatus(int status) => switch (status) {
  401 => 'notSignedIn',
  403 => 'forbidden',
  404 || 410 => 'notFound',
  408 || 504 => 'timedOut',
  409 || 412 || 423 => 'conflict',
  429 => 'rateLimited',
  501 || 503 => 'unavailable',
  >= 500 => 'serverError',
  _ => 'rejected',
};

/// The interface of the core that every variant of [kind] implements beside
/// its kind, when it is one of those that carry nothing else.
String? interfaceOfKind(String kind) => switch (kind) {
  'notFound' => 'NotFoundFailure',
  'alreadyExists' => 'AlreadyExistsFailure',
  _ => null,
};

/// The members of `ClientFailure` of a sealed family: the kind of each of
/// [variants], its class to its kind, and whether the call, which [writes]
/// or not, may have been applied although it failed.
String failureMembers(Map<String, String> variants, {required bool writes}) =>
    '''
  @override
  FailureKind get kind => switch (this) {
    ${[for (final MapEntry(:key, :value) in variants.entries) '$key() => FailureKind.$value,'].join('\n    ')}
  };

  @override
  bool get mayHaveBeenApplied => ${writes ? 'kind.canFollowAppliedWrite' : 'false'};''';
